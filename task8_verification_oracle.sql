SELECT book_id, title, copies 
FROM books 
WHERE book_id = 1;

SELECT borrow_id, book_id, member_id, borrow_date, due_date, return_date, status
FROM borrowings
ORDER BY borrow_id;

SELECT fn_available_copies(1) AS available_copies
FROM dual;

-- Call borrow procedure
BEGIN
  sp_borrow_book(1,1,14);
END;
/

-- Check book copies after borrow
SELECT book_id, title, copies 
FROM books 
WHERE book_id = 1;

SELECT borrow_id, book_id, member_id, borrow_date, due_date, return_date, status
FROM borrowings
ORDER BY borrow_id DESC FETCH FIRST 5 ROWS ONLY;

SELECT fn_available_copies(1) AS available_copies
FROM dual;


DECLARE
  v_last_borrow_id NUMBER;
BEGIN
  SELECT borrow_id
  INTO v_last_borrow_id
  FROM (
    SELECT borrow_id 
    FROM borrowings
    ORDER BY borrow_id DESC
  )
  WHERE ROWNUM = 1;

  sp_return_book(v_last_borrow_id);
END;
/

-- Check book copies after return
SELECT book_id, title, copies 
FROM books 
WHERE book_id = 1;

SELECT borrow_id, book_id, member_id, borrow_date, return_date, status
FROM borrowings
ORDER BY borrow_id DESC FETCH FIRST 5 ROWS ONLY;
