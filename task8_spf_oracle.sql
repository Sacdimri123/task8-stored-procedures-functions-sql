-- Paste everything below into Oracle Live SQL and RUN AS SCRIPT (F5)
SET DEFINE OFF;
SET SERVEROUTPUT ON;

-- ========== Safe drops (ignore errors if not present) ==========
BEGIN
  EXECUTE IMMEDIATE 'DROP PROCEDURE sp_borrow_book';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
  EXECUTE IMMEDIATE 'DROP PROCEDURE sp_return_book';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
  EXECUTE IMMEDIATE 'DROP FUNCTION fn_available_copies';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- ========== 1) Function: available copies ==========
CREATE OR REPLACE FUNCTION fn_available_copies(p_book_id IN NUMBER)
RETURN NUMBER
IS
  v_copies NUMBER;
BEGIN
  SELECT NVL(copies,0)
    INTO v_copies
    FROM books
   WHERE book_id = p_book_id;

  RETURN v_copies;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN 0;
  WHEN OTHERS THEN
    RETURN -1;
END fn_available_copies;
/
-- confirm function compiled
-- SELECT object_name, status FROM user_objects WHERE object_name = 'FN_AVAILABLE_COPIES';

-- ========== 2) Procedure: borrow a book ==========
CREATE OR REPLACE PROCEDURE sp_borrow_book(
  p_book_id   IN NUMBER,
  p_member_id IN NUMBER,
  p_days      IN NUMBER DEFAULT 14
)
IS
  v_copies NUMBER;
BEGIN
  -- lock the book row while we check and update
  SELECT NVL(copies,0)
    INTO v_copies
    FROM books
   WHERE book_id = p_book_id
   FOR UPDATE;

  IF v_copies <= 0 THEN
    RAISE_APPLICATION_ERROR(-20001, 'No copies available to borrow for book_id=' || p_book_id);
  END IF;

  INSERT INTO borrowings (book_id, member_id, borrow_date, due_date, status)
  VALUES (p_book_id, p_member_id, SYSDATE, SYSDATE + p_days, 'borrowed');

  UPDATE books
     SET copies = NVL(copies,0) - 1
   WHERE book_id = p_book_id;

  COMMIT;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK;
    RAISE_APPLICATION_ERROR(-20002, 'Book not found: ' || p_book_id);
  WHEN OTHERS THEN
    ROLLBACK;
    RAISE;
END sp_borrow_book;
/

-- ========== 3) Procedure: return a book ==========
CREATE OR REPLACE PROCEDURE sp_return_book(
  p_borrow_id IN NUMBER
)
IS
  v_book_id NUMBER;
  v_status  VARCHAR2(20);
BEGIN
  SELECT book_id, status
    INTO v_book_id, v_status
    FROM borrowings
   WHERE borrow_id = p_borrow_id
   FOR UPDATE;

  IF v_status = 'returned' THEN
    RAISE_APPLICATION_ERROR(-20003, 'This borrowing is already returned: ' || p_borrow_id);
  END IF;

  UPDATE borrowings
     SET return_date = SYSDATE,
         status = 'returned'
   WHERE borrow_id = p_borrow_id;

  UPDATE books
     SET copies = NVL(copies,0) + 1
   WHERE book_id = v_book_id;

  COMMIT;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    ROLLBACK;
    RAISE_APPLICATION_ERROR(-20004, 'Borrowing record not found: ' || p_borrow_id);
  WHEN OTHERS THEN
    ROLLBACK;
    RAISE;
END sp_return_book;
/

-- ========== Verification sequence ==========
PROMPT ===== Verification: BEFORE state =====
-- A) BEFORE: show book_id=1 info (change id if you want a different book)
SELECT book_id, title, copies FROM books WHERE book_id = 1;

PROMPT
PROMPT ===== Verification: BEFORE borrowings =====
SELECT borrow_id, book_id, member_id, borrow_date, due_date, return_date, status
FROM borrowings
ORDER BY borrow_id;

PROMPT
PROMPT ===== Call sp_borrow_book(1,1,14) =====
BEGIN
  -- Borrow book_id=1 by member_id=1 for 14 days
  sp_borrow_book(1,1,14);
  DBMS_OUTPUT.PUT_LINE('sp_borrow_book executed for book_id=1, member_id=1');
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('sp_borrow_book error: '||SQLERRM);
    RAISE;
END;
/
PROMPT
PROMPT ===== AFTER borrow: show book copies =====
SELECT book_id, title, copies FROM books WHERE book_id = 1;

PROMPT
PROMPT ===== AFTER borrow: recent borrowings (top 5) =====
SELECT borrow_id, book_id, member_id, borrow_date, due_date, return_date, status
FROM borrowings
ORDER BY borrow_id DESC
FETCH FIRST 5 ROWS ONLY;

PROMPT
PROMPT ===== Function: available copies for book_id=1 =====
SELECT fn_available_copies(1) AS available_copies FROM dual;

PROMPT
PROMPT ===== Now auto-find last borrow_id and call sp_return_book on it =====
DECLARE
  v_last_borrow_id  NUMBER;
BEGIN
  SELECT borrow_id
    INTO v_last_borrow_id
    FROM (
      SELECT borrow_id FROM borrowings ORDER BY borrow_id DESC
    )
   WHERE ROWNUM = 1;

  DBMS_OUTPUT.PUT_LINE('Found last borrow_id=' || v_last_borrow_id || ' - calling sp_return_book');
  sp_return_book(v_last_borrow_id);
  DBMS_OUTPUT.PUT_LINE('sp_return_book executed for borrow_id=' || v_last_borrow_id);
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    DBMS_OUTPUT.PUT_LINE('No borrowings found to return.');
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('Error when returning: ' || SQLERRM);
    RAISE;
END;
/
PROMPT
PROMPT ===== FINAL: show book copies after return =====
SELECT book_id, title, copies FROM books WHERE book_id = 1;

PROMPT
PROMPT ===== FINAL: show the borrowing row (most recent) =====
SELECT borrow_id, book_id, member_id, borrow_date, return_date, status
FROM borrowings
WHERE borrow_id = (SELECT borrow_id FROM borrowings ORDER BY borrow_id DESC FETCH FIRST 1 ROWS ONLY);
