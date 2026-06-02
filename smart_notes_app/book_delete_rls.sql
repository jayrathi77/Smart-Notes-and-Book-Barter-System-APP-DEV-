-- ============================================
-- Book Delete and Update RLS Policies
-- ============================================

-- Ensure RLS is enabled on books table
ALTER TABLE books ENABLE ROW LEVEL SECURITY;

-- ============================================
-- DELETE POLICY
-- Only allow delete if:
-- - User owns the book (auth.uid() = user_id)
-- - Book status is 'sold'
-- ============================================
CREATE POLICY "Allow delete sold books" ON books
FOR DELETE
USING (
  auth.uid() = ownerId 
  AND status = 'sold'
);

-- ============================================
-- UPDATE POLICY
-- Only allow update if:
-- - User owns the book (auth.uid() = user_id)
-- ============================================
CREATE POLICY "Allow update own books" ON books
FOR UPDATE
USING (auth.uid() = ownerId)
WITH CHECK (auth.uid() = ownerId);

-- ============================================
-- DROP OLD POLICIES IF THEY CONFLICT
-- (Run this if you have existing policies)
-- ============================================
-- DROP POLICY IF EXISTS "Allow update books" ON books;
-- DROP POLICY IF EXISTS "Allow delete books" ON books;
