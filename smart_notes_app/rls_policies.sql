-- ============================================
-- Smart Notes and Book Barter System
-- Row Level Security (RLS) Policies
-- ============================================

-- Enable RLS on all tables
ALTER TABLE books ENABLE ROW LEVEL SECURITY;
ALTER TABLE requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE chats ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

-- ============================================
-- BOOKS TABLE POLICIES
-- ============================================

-- Allow anyone to read books
CREATE POLICY "Allow read books" ON books
FOR SELECT USING (true);

-- Allow users to insert their own books
CREATE POLICY "Allow insert books" ON books
FOR INSERT WITH CHECK (user_id = auth.uid());

-- Allow book owners to update their books
CREATE POLICY "Allow update books" ON books
FOR UPDATE USING (user_id = auth.uid());

-- Allow book owners to delete their books
CREATE POLICY "Allow delete books" ON books
FOR DELETE USING (user_id = auth.uid());

-- ============================================
-- REQUESTS TABLE POLICIES
-- ============================================

-- Allow users to read their own requests (as requester or owner)
CREATE POLICY "Allow read requests" ON requests
FOR SELECT USING (requester_id = auth.uid() OR owner_id = auth.uid());

-- Allow users to create requests (only as requester)
CREATE POLICY "Allow insert requests" ON requests
FOR INSERT WITH CHECK (requester_id = auth.uid());

-- Allow owners to update request status
CREATE POLICY "Allow update requests" ON requests
FOR UPDATE USING (owner_id = auth.uid());

-- ============================================
-- CHATS TABLE POLICIES
-- ============================================

-- Allow chat participants to read their chats
CREATE POLICY "Allow read chats" ON chats
FOR SELECT USING (user1_id = auth.uid() OR user2_id = auth.uid());

-- Allow chat creation only if request is accepted
CREATE POLICY "Allow insert chats" ON chats
FOR INSERT WITH CHECK (
  EXISTS (
    SELECT 1 FROM requests 
    WHERE requests.id = request_id 
    AND requests.status = 'accepted'
  )
);

-- ============================================
-- MESSAGES TABLE POLICIES
-- ============================================

-- Allow chat participants to read messages
CREATE POLICY "Allow read messages" ON messages
FOR SELECT USING (
  EXISTS (
    SELECT 1 FROM chats 
    WHERE chats.id = chat_id 
    AND (chats.user1_id = auth.uid() OR chats.user2_id = auth.uid())
  )
);

-- Allow chat participants to send messages
CREATE POLICY "Allow insert messages" ON messages
FOR INSERT WITH CHECK (
  sender_id = auth.uid()
  AND EXISTS (
    SELECT 1 FROM chats 
    WHERE chats.id = chat_id 
    AND (chats.user1_id = auth.uid() OR chats.user2_id = auth.uid())
  )
);

-- ============================================
-- SECURITY FUNCTIONS
-- ============================================

-- Function to reject all other requests when one is accepted
CREATE OR REPLACE FUNCTION reject_other_requests()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.status = 'accepted' THEN
    UPDATE requests 
    SET status = 'rejected' 
    WHERE book_id = NEW.book_id 
    AND id != NEW.id 
    AND status = 'pending';
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to call the function
CREATE TRIGGER trigger_reject_other_requests
AFTER UPDATE OF status ON requests
FOR EACH ROW
WHEN (NEW.status = 'accepted')
EXECUTE FUNCTION reject_other_requests();

-- Function to update book availability when request is accepted
CREATE OR REPLACE FUNCTION update_book_availability()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.status = 'accepted' THEN
    UPDATE books SET available = false WHERE id = NEW.book_id;
  ELSIF NEW.status = 'rejected' AND OLD.status = 'accepted' THEN
    UPDATE books SET available = true WHERE id = NEW.book_id;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to call the function
CREATE TRIGGER trigger_update_book_availability
AFTER UPDATE OF status ON requests
FOR EACH ROW
EXECUTE FUNCTION update_book_availability();
