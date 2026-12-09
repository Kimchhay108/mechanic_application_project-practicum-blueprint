export interface ExternalGaragePlace {
  id: string;
  name: string;
  phone: string | null;
  address: string | null;
  latitude: number;
  longitude: number;
  is_verified: boolean;
  is_user_pin: boolean;
  source: "google_places" | "openstreetmap";
  geofence: {
    id: null;
    radius_meters: number;
    dwell_threshold_seconds: number;
    is_active: boolean;
  };
}

interface PlacesApiResult {
  place_id?: string;
  name?: string;
  vicinity?: string;
  geometry?: {
    location?: {
      lat?: number;
      lng?: number;
    };
  };
}

interface PlacesApiResponse {
  status?: string;
  results?: PlacesApiResult[];
}

interface OverpassElement {
  id: number;
  lat?: number;
  lon?: number;
  center?: { lat: number; lon: number };
  tags?: Record<string, string>;
}

interface OverpassResponse {
  elements?: OverpassElement[];
}

export async function fetchNearbyGoogleGarages(
  lat: number,
  lng: number,
  radiusMeters = 3000
): Promise<ExternalGaragePlace[]> {
  const apiKey = process.env.GOOGLE_PLACES_API_KEY?.trim();
  if (!apiKey || apiKey === "your_google_places_api_key_here") {
    return [];
  }

  try {
    const clampedRadius = Math.min(Math.max(Math.round(radiusMeters), 200), 10000);
    const url = new URL(
      "https://maps.googleapis.com/maps/api/place/nearbysearch/json"
    );
    url.searchParams.set("location", `${lat},${lng}`);
    url.searchParams.set("radius", String(clampedRadius));
    url.searchParams.set("type", "car_repair");
    url.searchParams.set("keyword", "motorcycle scooter auto repair");
    url.searchParams.set("key", apiKey);

    const res = await fetch(url.toString(), {
      signal: AbortSignal.timeout(5000),
    });
    if (!res.ok) {
      return [];
    }

    const payload = (await res.json()) as PlacesApiResponse;
    if (payload.status !== "OK" && payload.status !== "ZERO_RESULTS") {
      return [];
    }

    return (payload.results ?? [])
      .filter(
        (r) =>
          r.place_id &&
          r.name &&
          r.geometry?.location?.lat !== undefined &&
          r.geometry?.location?.lng !== undefined
      )
      .slice(0, 10)
      .map((r) => ({
        id: `gplace_${r.place_id}`,
        name: r.name!,
        phone: null,
        address: r.vicinity ?? null,
        latitude: r.geometry!.location!.lat!,
        longitude: r.geometry!.location!.lng!,
        is_verified: true,
        is_user_pin: false,
        source: "google_places" as const,
        geofence: {
          id: null,
          radius_meters: 50,
          dwell_threshold_seconds: 900,
          is_active: true,
        },
      }));
  } catch {
    return [];
  }
}

export async function fetchNearbyOsmGarages(
  lat: number,
  lng: number,
  radiusMeters = 3000
): Promise<ExternalGaragePlace[]> {
  try {
    const clampedRadius = Math.min(Math.max(Math.round(radiusMeters), 200), 10000);
    const overpassQuery = `[out:json][timeout:4];(node["shop"~"car_repair|motorcycle_repair"](around:${clampedRadius},${lat},${lng});way["shop"~"car_repair|motorcycle_repair"](around:${clampedRadius},${lat},${lng}););out center 10;`;
    const res = await fetch("https://overpass-api.de/api/interpreter", {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: `data=${encodeURIComponent(overpassQuery)}`,
      signal: AbortSignal.timeout(4500),
    });
    if (!res.ok) {
      return [];
    }

    const payload = (await res.json()) as OverpassResponse;
    return (payload.elements ?? [])
      .filter((el) => {
        const elLat = el.lat ?? el.center?.lat;
        const elLng = el.lon ?? el.center?.lon;
        return Boolean(el.tags?.name && elLat !== undefined && elLng !== undefined);
      })
      .slice(0, 10)
      .map((el) => {
        const tags = el.tags ?? {};
        const elLat = el.lat ?? el.center!.lat;
        const elLng = el.lon ?? el.center!.lon;
        const address = [tags["addr:street"], tags["addr:city"]]
          .filter(Boolean)
          .join(", ");
        return {
          id: `osm_${el.id}`,
          name: tags.name!,
          phone: tags.phone ?? tags["contact:phone"] ?? null,
          address: address || "OpenStreetMap · Phnom Penh",
          latitude: elLat,
          longitude: elLng,
          is_verified: true,
          is_user_pin: false,
          source: "openstreetmap" as const,
          geofence: {
            id: null,
            radius_meters: 50,
            dwell_threshold_seconds: 900,
            is_active: true,
          },
        };
      });
  } catch {
    return [];
  }
}
