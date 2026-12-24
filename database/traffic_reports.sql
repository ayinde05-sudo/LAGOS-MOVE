CREATE TABLE public.traffic_reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reporter_id UUID NOT NULL REFERENCES auth.users(id),
    report_type TEXT NOT NULL,
    road_name TEXT NOT NULL,
    location_description TEXT NOT NULL,
    direction TEXT,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    details TEXT,
    verification_status TEXT NOT NULL DEFAULT 'unverified',
    observed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at TIMESTAMPTZ NOT NULL DEFAULT (NOW() + INTERVAL '2 hours'),
    CHECK (report_type IN (
        'free_flowing',
        'slow_traffic',
        'heavy_traffic',
        'standstill',
        'accident',
        'flooding',
        'vehicle_breakdown',
        'road_closure',
        'roadworks',
        'obstruction'
    )),
    CHECK (verification_status IN ('unverified', 'verified', 'rejected')),
    CHECK (latitude IS NULL OR latitude BETWEEN -90 AND 90),
    CHECK (longitude IS NULL OR longitude BETWEEN -180 AND 180)
);

CREATE INDEX traffic_reports_created_at_idx
ON public.traffic_reports (created_at DESC);

CREATE INDEX traffic_reports_location_idx
ON public.traffic_reports (latitude, longitude);

ALTER TABLE public.traffic_reports ENABLE ROW LEVEL SECURITY;

GRANT SELECT ON public.traffic_reports TO anon, authenticated;
GRANT INSERT ON public.traffic_reports TO authenticated;

CREATE POLICY "Anyone can view current traffic reports"
ON public.traffic_reports
FOR SELECT
TO anon, authenticated
USING (
    expires_at > NOW()
    AND verification_status <> 'rejected'
);

CREATE POLICY "Authenticated users can submit reports"
ON public.traffic_reports
FOR INSERT
TO authenticated
WITH CHECK (
    reporter_id = auth.uid()
    AND verification_status = 'unverified'
);
