DROP POLICY IF EXISTS "Profiles are viewable by authenticated users" ON public.profiles;
DROP POLICY IF EXISTS "Public can view basic profile info" ON public.profiles;

CREATE POLICY "Authenticated can view permitted profile details"
ON public.profiles
FOR SELECT
TO authenticated
USING (
  id = (SELECT auth.uid())
  OR EXISTS (
    SELECT 1
    FROM public.mentors m
    WHERE m.profile_id = profiles.id
  )
  OR EXISTS (
    SELECT 1
    FROM public.reviews r
    WHERE r.student_id = profiles.id
  )
  OR EXISTS (
    SELECT 1
    FROM public.bookings b
    WHERE b.student_id = profiles.id
      AND EXISTS (
        SELECT 1
        FROM public.mentors m
        WHERE m.id = b.mentor_id
          AND m.profile_id = (SELECT auth.uid())
      )
  )
);

CREATE POLICY "Public can view mentor and review author basics"
ON public.profiles
FOR SELECT
TO anon
USING (
  EXISTS (
    SELECT 1
    FROM public.mentors m
    WHERE m.profile_id = profiles.id
  )
  OR EXISTS (
    SELECT 1
    FROM public.reviews r
    WHERE r.student_id = profiles.id
  )
);

REVOKE SELECT ON public.profiles FROM anon, authenticated;
GRANT SELECT (id, name, avatar, created_at) ON public.profiles TO anon, authenticated;

CREATE INDEX IF NOT EXISTS reviews_student_idx ON public.reviews (student_id);

DROP POLICY IF EXISTS "Authenticated can view avatars" ON storage.objects;
CREATE POLICY "Users can view own avatar"
ON storage.objects
FOR SELECT
TO authenticated
USING (
  bucket_id = 'avatars'
  AND (storage.foldername(name))[1] = (SELECT auth.uid()::text)
);