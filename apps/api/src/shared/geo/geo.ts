import { Type } from 'class-transformer';
import { IsNumber, Max, Min } from 'class-validator';
import { sql, SQL } from 'drizzle-orm';

export interface LatLng { lat: number; lng: number }

/** Кыргызстан с запасом: точки вне рамки — почти всегда перепутанные lat/lng. */
export const KG_BOUNDS = { minLat: 39.0, maxLat: 43.5, minLng: 69.0, maxLng: 80.5 } as const;

export class LatLngDto implements LatLng {
  @Type(() => Number) @IsNumber() @Min(KG_BOUNDS.minLat) @Max(KG_BOUNDS.maxLat)
  lat: number;

  @Type(() => Number) @IsNumber() @Min(KG_BOUNDS.minLng) @Max(KG_BOUNDS.maxLng)
  lng: number;
}

export const geoPoint = (p: LatLng): SQL => sql`ST_SetSRID(ST_MakePoint(${p.lng}, ${p.lat}), 4326)::geography`;

export const toLatLng = (lat: unknown, lng: unknown): LatLng => ({ lat: Number(lat), lng: Number(lng) });
