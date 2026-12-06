import { Inject, Injectable } from '@nestjs/common';
import { sql } from 'drizzle-orm';
import { DB, Db } from '../../../infrastructure/db/db.module';
import { geoPoint, LatLng, toLatLng } from '../../../shared/geo/geo';
import { Locality, LocalityRepository, Region } from '../domain/locality';

type Row = {
  id: number; region_id: number; kind: Locality['kind']; name_ru: string; name_ky: string;
  lat: number; lng: number; is_popular: boolean;
}

const COLUMNS = sql`l.id, l.region_id, l.kind, l.name_ru, l.name_ky, ST_Y(l.location::geometry) AS lat, ST_X(l.location::geometry) AS lng, l.is_popular`;

const toLocality = (r: Row): Locality => ({
  id: r.id, regionId: r.region_id, kind: r.kind, nameRu: r.name_ru, nameKy: r.name_ky,
  location: toLatLng(r.lat, r.lng), isPopular: r.is_popular,
});

@Injectable()
export class PgLocalityRepository extends LocalityRepository {
  constructor(@Inject(DB) private readonly db: Db) {
    super();
  }

  async search(query: string, limit: number): Promise<Locality[]> {
    const q = query.trim();
    if (!q) {
      const res = await this.db.execute<Row>(sql`SELECT ${COLUMNS} FROM localities l WHERE l.is_popular ORDER BY l.population DESC NULLS LAST LIMIT ${limit}`);
      return res.rows.map(toLocality);
    }
    // префикс слова важнее похожести; среди равных — крупнее выше
    const res = await this.db.execute<Row>(sql`
      WITH q AS (SELECT kg_search_norm(${q}) AS t)
      SELECT ${COLUMNS} FROM localities l, q
       WHERE l.search_text LIKE '%' || q.t || '%' OR q.t <% l.search_text
       ORDER BY (l.search_text LIKE q.t || '%' OR l.search_text LIKE '% ' || q.t || '%') DESC,
                word_similarity(q.t, l.search_text) DESC, l.population DESC NULLS LAST
       LIMIT ${limit}`);
    return res.rows.map(toLocality);
  }

  async nearest(p: LatLng): Promise<Locality | null> {
    const res = await this.db.execute<Row>(sql`
      SELECT ${COLUMNS} FROM localities l
       WHERE ST_DWithin(l.location, ${geoPoint(p)}, 30000)
       ORDER BY l.location <-> ${geoPoint(p)} LIMIT 1`);
    return res.rows[0] ? toLocality(res.rows[0]) : null;
  }

  async findMany(ids: number[]): Promise<Locality[]> {
    if (!ids.length) return [];
    const res = await this.db.execute<Row>(sql`SELECT ${COLUMNS} FROM localities l WHERE l.id IN (${sql.join(ids.map((id) => sql`${id}`), sql`, `)})`);
    return res.rows.map(toLocality);
  }

  async regions(): Promise<Region[]> {
    const res = await this.db.execute<{ id: number; name_ru: string; name_ky: string }>(sql`SELECT id, name_ru, name_ky FROM regions ORDER BY id`);
    return res.rows.map((r) => ({ id: r.id, nameRu: r.name_ru, nameKy: r.name_ky }));
  }
}
