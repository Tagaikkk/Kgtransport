import type { LatLng } from '../../../shared/geo/geo';

export interface Region { id: number; nameRu: string; nameKy: string }

export interface Locality {
  id: number;
  regionId: number;
  kind: 'city' | 'town' | 'village';
  nameRu: string;
  nameKy: string;
  location: LatLng;
  isPopular: boolean;
}

export abstract class LocalityRepository {
  /** Пустой запрос — популярные направления; иначе нечёткий поиск по ru/ky/латинице. */
  abstract search(query: string, limit: number): Promise<Locality[]>;
  abstract nearest(p: LatLng): Promise<Locality | null>;
  abstract findMany(ids: number[]): Promise<Locality[]>;
  abstract regions(): Promise<Region[]>;
}
