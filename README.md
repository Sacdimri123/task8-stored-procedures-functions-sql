# Task 8 — Stored Procedures and Functions (Oracle SQL)

This project is part of my SQL Developer Internship at Elevate Labs.  
It demonstrates the creation and usage of **stored procedures** and **functions** in Oracle SQL, applied to a library management system.

---

## Objectives
- Define **stored procedures** (`sp_borrow_book`, `sp_return_book`) for reusable logic.
- Define a **function** (`fn_available_copies`) to return available copies of a book.
- Show how to modularize SQL logic for maintainability.
- Verify behavior using SELECT statements before and after execution.

---

## Repository Structure
.
├── task8_spf_oracle.sql # Stored procedures & function definitions
├── task8_verification_oracle.sql # Queries and calls to verify outputs
├── screenshots/
│ ├── task8_before_books.png
│ ├── task8_before_borrowings.png
│ ├── task8_fn_available_before.png
│ ├── task8_after_borrow_books.png
│ ├── task8_after_borrow_borrowings.png
│ ├── task8_fn_available_after.png
│ ├── task8_after_return_books.png
│ └── task8_after_return_borrowings.png

---

## Key Code

### Function: Check Available Copies
```sql
CREATE OR REPLACE FUNCTION fn_available_copies(p_book_id IN NUMBER)
RETURN NUMBER
IS
  v_copies NUMBER;
BEGIN
  SELECT NVL(copies,0) INTO v_copies FROM books WHERE book_id = p_book_id;
  RETURN v_copies;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RETURN 0;
  WHEN OTHERS THEN
    RETURN -1;
END fn_available_copies;
Procedure: Borrow a Book
CREATE OR REPLACE PROCEDURE sp_borrow_book(
  p_book_id   IN NUMBER,
  p_member_id IN NUMBER,
  p_days      IN NUMBER DEFAULT 14
)
IS
  v_copies NUMBER;
BEGIN
  SELECT NVL(copies,0) INTO v_copies FROM books WHERE book_id = p_book_id FOR UPDATE;

  IF v_copies <= 0 THEN
    RAISE_APPLICATION_ERROR(-20001, 'No copies available for book_id=' || p_book_id);
  END IF;

  INSERT INTO borrowings (book_id, member_id, borrow_date, due_date, status)
  VALUES (p_book_id, p_member_id, SYSDATE, SYSDATE + p_days, 'borrowed');

  UPDATE books SET copies = NVL(copies,0) - 1 WHERE book_id = p_book_id;

  COMMIT;
END sp_borrow_book;
Procedure: Return a Book
CREATE OR REPLACE PROCEDURE sp_return_book(
  p_borrow_id IN NUMBER
)
IS
  v_book_id NUMBER;
  v_status  VARCHAR2(20);
BEGIN
  SELECT book_id, status INTO v_book_id, v_status
  FROM borrowings WHERE borrow_id = p_borrow_id FOR UPDATE;

  IF v_status = 'returned' THEN
    RAISE_APPLICATION_ERROR(-20003, 'Already returned: ' || p_borrow_id);
  END IF;

  UPDATE borrowings
  SET return_date = SYSDATE, status = 'returned'
  WHERE borrow_id = p_borrow_id;

  UPDATE books SET copies = NVL(copies,0) + 1 WHERE book_id = v_book_id;

  COMMIT;
END sp_return_book;
Verification Queries and Screenshots
1. Books before borrow
File: task8_before_books.png
SELECT book_id, title, copies 
FROM books 
WHERE book_id = 1;
2. Borrowings before borrow
File: task8_before_borrowings.png
SELECT borrow_id, book_id, member_id, borrow_date, due_date, return_date, status
FROM borrowings
ORDER BY borrow_id;
3. Function check before borrow
File: task8_fn_available_before.png
SELECT fn_available_copies(1) AS available_copies
FROM dual;
4. Copies after borrow
File: task8_after_borrow_books.png
SELECT book_id, title, copies 
FROM books 
WHERE book_id = 1;
5. Borrowings after borrow
File: task8_after_borrow_borrowings.png
SELECT borrow_id, book_id, member_id, borrow_date, due_date, return_date, status
FROM borrowings
ORDER BY borrow_id DESC FETCH FIRST 5 ROWS ONLY;
6. Function check after borrow
File: task8_fn_available_after.png
SELECT fn_available_copies(1) AS available_copies
FROM dual;
7. Copies after return
File: task8_after_return_books.png
SELECT book_id, title, copies 
FROM books 
WHERE book_id = 1;
8. Borrowings after return
File: task8_after_return_borrowings.png
SELECT borrow_id, book_id, member_id, borrow_date, return_date, status
FROM borrowings
ORDER BY borrow_id DESC FETCH FIRST 5 ROWS ONLY;
Outcome
Successfully implemented stored procedures and functions in Oracle SQL.
Verified behavior before and after borrowing and returning.
Demonstrated how to modularize SQL logic for reusability and maintainability.
Author: Sachin Dimri
Internship: SQL Developer Intern @ Elevate Labs
