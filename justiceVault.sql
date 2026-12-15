-- JusticeVault: complete SQL (MySQL 8.0). Arjun Kumar | 2510992693 | G8
-- Run top to bottom on an empty server. All data is synthetic.
-- Some statements near the end are meant to give an error (see the notes there).

-- ===== Phase 3, Section 7: tables =====
DROP DATABASE IF EXISTS justicevault;
CREATE DATABASE justicevault;
USE justicevault;

CREATE TABLE ROLE (
    Role_ID       INT AUTO_INCREMENT NOT NULL,
    Role_Name     VARCHAR(50)  NOT NULL UNIQUE,
    Description   VARCHAR(255),
    PRIMARY KEY (Role_ID)
) ENGINE=InnoDB;

CREATE TABLE DEPARTMENT (
    Department_ID    INT AUTO_INCREMENT NOT NULL,
    Department_Name  VARCHAR(100) NOT NULL UNIQUE,
    Department_Type  VARCHAR(50)  NOT NULL,
    Location         VARCHAR(100),
    PRIMARY KEY (Department_ID)
) ENGINE=InnoDB;

CREATE TABLE DOCUMENT_TYPE (
    Document_Type_ID  INT AUTO_INCREMENT NOT NULL,
    Type_Name         VARCHAR(80)  NOT NULL UNIQUE,
    Description       VARCHAR(255),
    Retention_Days    INT NOT NULL CHECK (Retention_Days > 0),
    PRIMARY KEY (Document_Type_ID)
) ENGINE=InnoDB;

CREATE TABLE USERS (
    User_ID        INT AUTO_INCREMENT NOT NULL,
    Username       VARCHAR(50)  NOT NULL UNIQUE,
    Email          VARCHAR(100) NOT NULL UNIQUE,
    Password_Hash  VARCHAR(255) NOT NULL,
    Status         VARCHAR(10)  NOT NULL DEFAULT 'Active'
                   CHECK (Status IN ('Active','Inactive','Locked')),
    Role_ID        INT NOT NULL,
    PRIMARY KEY (User_ID),
    CONSTRAINT fk_users_role_id FOREIGN KEY (Role_ID)
        REFERENCES ROLE(Role_ID) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE OFFICER (
    Officer_ID     INT AUTO_INCREMENT NOT NULL,
    Name           VARCHAR(100) NOT NULL,
    Badge_No       VARCHAR(20)  NOT NULL UNIQUE,
    Designation    VARCHAR(60)  NOT NULL,
    Department_ID  INT NOT NULL,
    User_ID        INT UNIQUE,
    PRIMARY KEY (Officer_ID),
    CONSTRAINT fk_officer_department_id FOREIGN KEY (Department_ID)
        REFERENCES DEPARTMENT(Department_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_officer_user_id FOREIGN KEY (User_ID)
        REFERENCES USERS(User_ID) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE CASES (
    Case_ID     INT AUTO_INCREMENT NOT NULL,
    Case_No     VARCHAR(30)  NOT NULL UNIQUE,
    Case_Type   VARCHAR(40)  NOT NULL,
    Title       VARCHAR(200) NOT NULL,
    Open_Date   DATE NOT NULL,
    Close_Date  DATE,
    Priority    VARCHAR(10) NOT NULL
                CHECK (Priority IN ('Low','Medium','High','Critical')),
    Status      VARCHAR(20) NOT NULL DEFAULT 'Open'
                CHECK (Status IN ('Open','Under Investigation','Under Review',
                                  'Filed','Closed','Archived')),
    PRIMARY KEY (Case_ID),
    CHECK (Status <> 'Closed' OR Close_Date IS NOT NULL),
    CHECK (Close_Date IS NULL OR Close_Date >= Open_Date)
) ENGINE=InnoDB;

CREATE TABLE PERSON (
    Person_ID        INT AUTO_INCREMENT NOT NULL,
    Name             VARCHAR(100) NOT NULL,
    DOB              DATE,
    Contact          VARCHAR(50),
    Address          VARCHAR(255),
    Identifier_Type  VARCHAR(30),
    PRIMARY KEY (Person_ID)
) ENGINE=InnoDB;

CREATE TABLE DOCUMENT (
    Document_ID       INT AUTO_INCREMENT NOT NULL,
    Document_Name     VARCHAR(150) NOT NULL,
    Document_Type_ID  INT NOT NULL,
    Case_ID           INT NOT NULL,
    Sensitivity_Level VARCHAR(15) NOT NULL
        CHECK (Sensitivity_Level IN ('Public','Internal','Confidential','Restricted')),
    File_Hash         CHAR(64) NOT NULL,
    PRIMARY KEY (Document_ID),
    CONSTRAINT fk_document_document_type_id FOREIGN KEY (Document_Type_ID)
        REFERENCES DOCUMENT_TYPE(Document_Type_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_document_case_id FOREIGN KEY (Case_ID)
        REFERENCES CASES(Case_ID) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE DOCUMENT_VERSION (
    Version_ID   INT AUTO_INCREMENT NOT NULL,
    Document_ID  INT NOT NULL,
    Version_No   INT NOT NULL CHECK (Version_No >= 1),
    File_Hash    CHAR(64) NOT NULL,
    Storage_Ref  VARCHAR(255) NOT NULL,
    Uploaded_By  INT NOT NULL,
    Uploaded_At  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (Version_ID),
    UNIQUE (Document_ID, Version_No),
    CONSTRAINT fk_document_version_document_id FOREIGN KEY (Document_ID)
        REFERENCES DOCUMENT(Document_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_document_version_uploaded_by FOREIGN KEY (Uploaded_By)
        REFERENCES OFFICER(Officer_ID) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE EVIDENCE (
    Evidence_ID     INT AUTO_INCREMENT NOT NULL,
    Case_ID         INT NOT NULL,
    Evidence_Type   VARCHAR(40) NOT NULL,
    Description     VARCHAR(255),
    Collected_At    DATETIME NOT NULL,
    Collected_By    INT NOT NULL,
    Storage_Ref     VARCHAR(255) NOT NULL,
    Integrity_Hash  CHAR(64) NOT NULL,
    Status          VARCHAR(15) NOT NULL DEFAULT 'Collected'
        CHECK (Status IN ('Collected','Verified','Under Review','Released','Archived')),
    PRIMARY KEY (Evidence_ID),
    CONSTRAINT fk_evidence_case_id FOREIGN KEY (Case_ID)
        REFERENCES CASES(Case_ID) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_evidence_collected_by FOREIGN KEY (Collected_By)
        REFERENCES OFFICER(Officer_ID) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE CASE_OFFICER (
    Case_ID          INT NOT NULL,
    Officer_ID       INT NOT NULL,
    Assignment_Role  VARCHAR(40) NOT NULL,
    Assigned_Date    DATE NOT NULL,
    Unassigned_Date  DATE,
    PRIMARY KEY (Case_ID, Officer_ID),
    CHECK (Unassigned_Date IS NULL OR Unassigned_Date >= Assigned_Date),
    CONSTRAINT fk_case_officer_case_id FOREIGN KEY (Case_ID)
        REFERENCES CASES(Case_ID) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_case_officer_officer_id FOREIGN KEY (Officer_ID)
        REFERENCES OFFICER(Officer_ID) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE CASE_PERSON (
    Case_ID      INT NOT NULL,
    Person_ID    INT NOT NULL,
    Person_Role  VARCHAR(20) NOT NULL
        CHECK (Person_Role IN ('Complainant','Victim','Accused','Witness','Other')),
    Added_On     DATE NOT NULL DEFAULT (CURRENT_DATE),
    PRIMARY KEY (Case_ID, Person_ID),
    CONSTRAINT fk_case_person_case_id FOREIGN KEY (Case_ID)
        REFERENCES CASES(Case_ID) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_case_person_person_id FOREIGN KEY (Person_ID)
        REFERENCES PERSON(Person_ID) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE ACCESS_PERMISSION (
    User_ID           INT NOT NULL,
    Case_ID           INT NOT NULL,
    Permission_Level  VARCHAR(10) NOT NULL
        CHECK (Permission_Level IN ('View','Edit','Manage')),
    Granted_At        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Expires_At        DATETIME,
    PRIMARY KEY (User_ID, Case_ID),
    CHECK (Expires_At IS NULL OR Expires_At > Granted_At),
    CONSTRAINT fk_access_permission_user_id FOREIGN KEY (User_ID)
        REFERENCES USERS(User_ID) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_access_permission_case_id FOREIGN KEY (Case_ID)
        REFERENCES CASES(Case_ID) ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- Rule 6: version history is immutable
DELIMITER //
CREATE TRIGGER trg_docver_no_update BEFORE UPDATE ON DOCUMENT_VERSION
FOR EACH ROW BEGIN
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Document versions are immutable; upload a new version instead.';
END//
CREATE TRIGGER trg_docver_no_delete BEFORE DELETE ON DOCUMENT_VERSION
FOR EACH ROW BEGIN
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Document versions cannot be deleted.';
END//
DELIMITER ;

-- ===== Phase 3, Section 8: sample data =====
USE justicevault;
INSERT INTO ROLE (Role_ID, Role_Name, Description) VALUES
(1,'Admin','Full system administration'),
(2,'Investigator','Works on assigned cases'),
(3,'Reviewer','Reviews case records');
INSERT INTO DEPARTMENT (Department_ID, Department_Name, Department_Type, Location) VALUES
(1,'Cyber Crime Cell','Police','Chandigarh'),
(2,'State Forensic Lab','Forensics','Mohali'),
(3,'Legal Affairs Branch','Legal','Patiala');
INSERT INTO DOCUMENT_TYPE (Document_Type_ID, Type_Name, Description, Retention_Days) VALUES
(1,'FIR','First Information Report',3650),
(2,'Charge Sheet','Final report filed in court',3650),
(3,'Forensic Report','Lab analysis of collected items',1825);
INSERT INTO USERS (User_ID, Username, Email, Password_Hash, Status, Role_ID) VALUES
(1,'admin_ravi','ravi.admin@jv.example',SHA2('pw-admin-ravi',256),'Active',1),
(2,'insp_meera','meera.s@jv.example',SHA2('pw-insp-meera',256),'Active',2),
(3,'insp_karan','karan.s@jv.example',SHA2('pw-insp-karan',256),'Active',2),
(4,'rev_simran','simran.k@jv.example',SHA2('pw-rev-simran',256),'Active',3),
(5,'rev_old','old.reviewer@jv.example',SHA2('pw-rev-old',256),'Inactive',3);
INSERT INTO OFFICER (Officer_ID, Name, Badge_No, Designation, Department_ID, User_ID) VALUES
(1,'Meera Sharma','PB-1001','Inspector',1,2),
(2,'Karan Singh','PB-1002','Sub-Inspector',1,3),
(3,'Anita Verma','FL-2001','Forensic Analyst',2,NULL),
(4,'Simran Kaur','LG-3001','Legal Officer',3,4);
INSERT INTO CASES (Case_ID, Case_No, Case_Type, Title, Open_Date, Close_Date, Priority, Status) VALUES
(1,'CASE-2026-001','Cyber Fraud','Online banking fraud ring','2026-01-10',NULL,'High','Under Investigation'),
(2,'CASE-2026-002','Theft','Warehouse theft','2026-02-05','2026-06-20','Medium','Closed'),
(3,'CASE-2026-003','Assault','Street assault complaint','2026-03-15',NULL,'Critical','Open');
INSERT INTO PERSON (Person_ID, Name, DOB, Contact, Address, Identifier_Type) VALUES
(1,'Rohit Malhotra','1988-04-12','555-0101','Sector 17, Chandigarh','Synthetic-ID'),
(2,'Pooja Arora','1992-09-30','555-0102','Phase 5, Mohali','Synthetic-ID'),
(3,'Gurpreet Gill','1985-01-21','555-0103','Model Town, Patiala','Passport-like'),
(4,'Neha Bansal','1999-07-08','555-0104','Sector 22, Chandigarh','Synthetic-ID');
INSERT INTO DOCUMENT (Document_ID, Document_Name, Document_Type_ID, Case_ID, Sensitivity_Level, File_Hash) VALUES
(1,'FIR_001.pdf',1,1,'Confidential',SHA2('FIR_001 v2',256)),
(2,'Forensic_Report_001.pdf',3,1,'Restricted',SHA2('Forensic_Report_001 v1',256)),
(3,'FIR_002.pdf',1,2,'Internal',SHA2('FIR_002 v1',256)),
(4,'FIR_003.pdf',1,3,'Confidential',SHA2('FIR_003 v1',256));
INSERT INTO DOCUMENT_VERSION (Version_ID, Document_ID, Version_No, File_Hash, Storage_Ref, Uploaded_By, Uploaded_At) VALUES
(1,1,1,SHA2('FIR_001 v1',256),'vault/case1/fir_001_v1.pdf',1,'2026-01-10 10:30:00'),
(2,1,2,SHA2('FIR_001 v2',256),'vault/case1/fir_001_v2.pdf',2,'2026-01-12 15:00:00'),
(3,2,1,SHA2('Forensic_Report_001 v1',256),'vault/case1/forensic_001_v1.pdf',3,'2026-01-20 11:45:00'),
(4,3,1,SHA2('FIR_002 v1',256),'vault/case2/fir_002_v1.pdf',1,'2026-02-05 09:10:00'),
(5,4,1,SHA2('FIR_003 v1',256),'vault/case3/fir_003_v1.pdf',2,'2026-03-15 17:30:00');
INSERT INTO EVIDENCE (Evidence_ID, Case_ID, Evidence_Type, Description, Collected_At, Collected_By, Storage_Ref, Integrity_Hash, Status) VALUES
(1,1,'Digital','Seized laptop disk image','2026-01-11 09:15:00',3,'vault/ev/ev1.img',SHA2('ev1',256),'Verified'),
(2,1,'Audio','Recorded phone call','2026-01-14 13:00:00',2,'vault/ev/ev2.wav',SHA2('ev2',256),'Collected'),
(3,2,'Physical','CCTV hard drive','2026-02-06 14:00:00',2,'vault/ev/ev3.bin',SHA2('ev3',256),'Released'),
(4,3,'Video','Mobile phone footage','2026-03-16 18:20:00',2,'vault/ev/ev4.mp4',SHA2('ev4',256),'Under Review');
INSERT INTO CASE_OFFICER (Case_ID, Officer_ID, Assignment_Role, Assigned_Date, Unassigned_Date) VALUES
(1,1,'Lead Investigator','2026-01-10',NULL),
(1,3,'Forensic Analyst','2026-01-11',NULL),
(2,2,'Lead Investigator','2026-02-05','2026-06-20'),
(3,2,'Lead Investigator','2026-03-15',NULL),
(3,4,'Legal Reviewer','2026-03-20',NULL);
INSERT INTO CASE_PERSON (Case_ID, Person_ID, Person_Role, Added_On) VALUES
(1,1,'Accused','2026-01-10'),(1,2,'Complainant','2026-01-10'),(2,3,'Complainant','2026-02-05'),
(3,4,'Victim','2026-03-15'),(3,1,'Witness','2026-03-16');
INSERT INTO ACCESS_PERMISSION (User_ID, Case_ID, Permission_Level, Granted_At, Expires_At) VALUES
(2,1,'Manage','2026-01-10 11:00:00',NULL),
(3,2,'Edit','2026-02-05 10:00:00','2026-12-31 23:59:59'),
(4,1,'View','2026-02-01 09:00:00','2026-12-31 23:59:59'),
(4,3,'View','2026-03-20 10:00:00',NULL);

-- ===== Phase 3, Section 9.3: subqueries =====
USE justicevault;

-- 1. documents that belong to High or Critical cases
SELECT Document_Name FROM DOCUMENT
WHERE Case_ID IN (SELECT Case_ID FROM CASES WHERE Priority IN ('High', 'Critical'));

-- 2. officers who have not uploaded any version
SELECT Name FROM OFFICER
WHERE Officer_ID NOT IN (SELECT Uploaded_By FROM DOCUMENT_VERSION);

-- 3. documents that have more than one version
SELECT Document_Name FROM DOCUMENT
WHERE Document_ID IN (SELECT Document_ID FROM DOCUMENT_VERSION
                      GROUP BY Document_ID HAVING COUNT(*) > 1);

-- 4. latest version of each document (correlated subquery)
SELECT v.Document_ID, v.Version_No FROM DOCUMENT_VERSION v
WHERE v.Version_No = (SELECT MAX(Version_No) FROM DOCUMENT_VERSION
                      WHERE Document_ID = v.Document_ID);

-- ===== Phase 3, Section 12: indexes =====
CREATE INDEX idx_cases_status ON CASES (Status);
CREATE INDEX idx_access_expires ON ACCESS_PERMISSION (Expires_At);
CREATE INDEX idx_person_name ON PERSON (Name);

-- ===== Phase 4, Section 5: views =====
CREATE OR REPLACE VIEW v_case_overview AS
SELECT c.Case_No, c.Title, c.Status,
       (SELECT COUNT(*) FROM DOCUMENT d WHERE d.Case_ID = c.Case_ID) AS Documents,
       (SELECT COUNT(*) FROM EVIDENCE e WHERE e.Case_ID = c.Case_ID) AS Evidence
FROM CASES c;

CREATE OR REPLACE VIEW v_user_public AS
SELECT u.User_ID, u.Username, u.Email, u.Status, r.Role_Name
FROM USERS u JOIN ROLE r ON r.Role_ID = u.Role_ID;

CREATE OR REPLACE VIEW v_latest_version AS
SELECT d.Document_Name, v.Version_No, o.Name AS Uploaded_By, v.Uploaded_At
FROM DOCUMENT_VERSION v
JOIN DOCUMENT d ON d.Document_ID = v.Document_ID
JOIN OFFICER o ON o.Officer_ID = v.Uploaded_By
WHERE v.Version_No = (SELECT MAX(Version_No) FROM DOCUMENT_VERSION
                      WHERE Document_ID = v.Document_ID);

SELECT * FROM v_case_overview;
SELECT * FROM v_user_public;
SELECT * FROM v_latest_version;

-- ===== Phase 4, Sections 1 to 4: the 8 programs and their test calls =====
-- JusticeVault: MySQL programs (2 cursors, 2 procedures, 2 functions, 2 triggers)
-- Arjun Kumar | 2510992693 | G8
-- Run this file after the Phase 3 tables and sample data are loaded.
-- The functions come first because the cursor and the procedure use them.

USE justicevault;

-- ============================================================
-- FUNCTION 1 - fn_case_age_days
-- ============================================================
DROP FUNCTION IF EXISTS fn_case_age_days;
DELIMITER //
CREATE FUNCTION fn_case_age_days(p_case_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_open  DATE;
    DECLARE v_close DATE;
    DECLARE v_found INT DEFAULT 1;

    -- if the case is not in the table, v_found becomes 0
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;

    SELECT Open_Date, Close_Date INTO v_open, v_close
    FROM CASES WHERE Case_ID = p_case_id;

    IF v_found = 0 THEN
        RETURN -1;
    END IF;

    -- case still running: count till today
    IF v_close IS NULL THEN
        RETURN DATEDIFF(CURDATE(), v_open);
    END IF;

    RETURN DATEDIFF(v_close, v_open);
END//
DELIMITER ;

-- ============================================================
-- FUNCTION 2 - fn_is_valid_hash
-- ============================================================
DROP FUNCTION IF EXISTS fn_is_valid_hash;
DELIMITER //
CREATE FUNCTION fn_is_valid_hash(p_hash VARCHAR(100))
RETURNS TINYINT(1)
DETERMINISTIC
BEGIN
    -- no hash given
    IF p_hash IS NULL THEN
        RETURN 0;
    END IF;

    -- a SHA-256 hash is exactly 64 hex characters
    IF p_hash REGEXP '^[0-9a-fA-F]{64}$' THEN
        RETURN 1;
    END IF;

    RETURN 0;
END//
DELIMITER ;

-- ============================================================
-- CURSOR PROGRAM 1 - sp_case_summary
-- ============================================================
DROP PROCEDURE IF EXISTS sp_case_summary;
DELIMITER //
CREATE PROCEDURE sp_case_summary(OUT p_total INT)
BEGIN
    DECLARE v_done     INT DEFAULT 0;
    DECLARE v_case_id  INT;
    DECLARE v_case_no  VARCHAR(30);
    DECLARE v_status   VARCHAR(20);
    DECLARE v_docs     INT;
    DECLARE v_evidence INT;
    DECLARE v_age      INT;
    DECLARE v_note     VARCHAR(30);

    -- cursor: gives one case at a time
    DECLARE cur_cases CURSOR FOR
        SELECT Case_ID, Case_No, Status FROM CASES;

    -- when there are no more rows, stop the loop
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    -- if anything goes wrong
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS tmp_summary;
        SET p_total = -1;
        SELECT 'Error: could not make the summary' AS message;
    END;

    SET p_total = 0;
    DROP TEMPORARY TABLE IF EXISTS tmp_summary;
    CREATE TEMPORARY TABLE tmp_summary (
        Case_No   VARCHAR(30),
        Status    VARCHAR(20),
        Age_Days  INT,
        Documents INT,
        Evidence  INT,
        Note      VARCHAR(30)
    );

    OPEN cur_cases;
    read_loop: LOOP
        FETCH cur_cases INTO v_case_id, v_case_no, v_status;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        SELECT COUNT(*) INTO v_docs FROM DOCUMENT WHERE Case_ID = v_case_id;
        SELECT COUNT(*) INTO v_evidence FROM EVIDENCE WHERE Case_ID = v_case_id;
        SET v_age = fn_case_age_days(v_case_id);

        IF v_evidence = 0 THEN
            SET v_note = 'No evidence yet';
        ELSE
            SET v_note = 'OK';
        END IF;

        INSERT INTO tmp_summary
        VALUES (v_case_no, v_status, v_age, v_docs, v_evidence, v_note);
        SET p_total = p_total + 1;
    END LOOP;
    CLOSE cur_cases;

    SELECT * FROM tmp_summary;
    DROP TEMPORARY TABLE tmp_summary;
END//
DELIMITER ;

-- ============================================================
-- CURSOR PROGRAM 2 - sp_remove_expired_access
-- ============================================================
DROP PROCEDURE IF EXISTS sp_remove_expired_access;
DELIMITER //
CREATE PROCEDURE sp_remove_expired_access(OUT p_removed INT)
BEGIN
    DECLARE v_done    INT DEFAULT 0;
    DECLARE v_user_id INT;
    DECLARE v_case_id INT;

    -- cursor: access rows whose expiry time is already over
    DECLARE cur_expired CURSOR FOR
        SELECT User_ID, Case_ID
        FROM ACCESS_PERMISSION
        WHERE Expires_At IS NOT NULL AND Expires_At < NOW();

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    -- on error undo everything
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_removed = -1;
    END;

    SET p_removed = 0;
    START TRANSACTION;

    OPEN cur_expired;
    read_loop: LOOP
        FETCH cur_expired INTO v_user_id, v_case_id;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        DELETE FROM ACCESS_PERMISSION
        WHERE User_ID = v_user_id AND Case_ID = v_case_id;
        SET p_removed = p_removed + 1;
    END LOOP;
    CLOSE cur_expired;

    COMMIT;
END//
DELIMITER ;

-- ============================================================
-- PROCEDURE 1 - sp_add_version
-- ============================================================
DROP PROCEDURE IF EXISTS sp_add_version;
DELIMITER //
CREATE PROCEDURE sp_add_version(
    IN  p_doc_id     INT,
    IN  p_hash       CHAR(64),
    IN  p_ref        VARCHAR(255),
    IN  p_officer_id INT,
    OUT p_version    INT,
    OUT p_message    VARCHAR(100))
BEGIN
    DECLARE v_next INT;

    -- if anything fails, undo and tell the user
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_version = -1;
        SET p_message = 'Error: version was not added';
    END;

    -- check the hash with my function
    IF fn_is_valid_hash(p_hash) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Hash is not valid';
    END IF;

    START TRANSACTION;

    -- next version number = highest one + 1
    SELECT IFNULL(MAX(Version_No), 0) + 1 INTO v_next
    FROM DOCUMENT_VERSION WHERE Document_ID = p_doc_id;

    INSERT INTO DOCUMENT_VERSION
        (Document_ID, Version_No, File_Hash, Storage_Ref, Uploaded_By)
    VALUES (p_doc_id, v_next, p_hash, p_ref, p_officer_id);

    COMMIT;
    SET p_version = v_next;
    SET p_message = 'Version added';
END//
DELIMITER ;

-- ============================================================
-- PROCEDURE 2 - sp_add_case
-- ============================================================
DROP PROCEDURE IF EXISTS sp_add_case;
DELIMITER //
CREATE PROCEDURE sp_add_case(
    IN  p_case_no    VARCHAR(30),
    IN  p_case_type  VARCHAR(40),
    IN  p_title      VARCHAR(200),
    IN  p_open_date  DATE,
    IN  p_priority   VARCHAR(10),
    IN  p_officer_id INT,
    OUT p_case_id    INT,
    OUT p_message    VARCHAR(100))
BEGIN
    -- error 1062 = duplicate value (same Case_No again)
    DECLARE EXIT HANDLER FOR 1062
    BEGIN
        ROLLBACK;
        SET p_case_id = NULL;
        SET p_message = 'Error: case number already exists';
    END;

    -- any other error
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_case_id = NULL;
        SET p_message = 'Error: case was not saved';
    END;

    START TRANSACTION;

    INSERT INTO CASES (Case_No, Case_Type, Title, Open_Date, Priority)
    VALUES (p_case_no, p_case_type, p_title, p_open_date, p_priority);

    SET p_case_id = LAST_INSERT_ID();

    -- every case needs an officer
    INSERT INTO CASE_OFFICER (Case_ID, Officer_ID, Assignment_Role, Assigned_Date)
    VALUES (p_case_id, p_officer_id, 'Lead Investigator', p_open_date);

    COMMIT;
    SET p_message = 'Case added';
END//
DELIMITER ;

-- ============================================================
-- TRIGGER 1 - trg_case_status_check
-- ============================================================
DROP TRIGGER IF EXISTS trg_case_status_check;
DELIMITER //
CREATE TRIGGER trg_case_status_check
BEFORE UPDATE ON CASES
FOR EACH ROW
BEGIN
    -- OLD = value in the table, NEW = value we are trying to save
    IF OLD.Status = 'Closed' AND NEW.Status NOT IN ('Closed', 'Archived') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'A closed case cannot be reopened';
    END IF;

    -- closing without a date: put today's date
    IF NEW.Status = 'Closed' AND NEW.Close_Date IS NULL THEN
        SET NEW.Close_Date = CURDATE();
    END IF;
END//
DELIMITER ;

-- ============================================================
-- TRIGGER 2 - trg_version_hash
-- ============================================================
DROP TRIGGER IF EXISTS trg_version_hash;
DELIMITER //
CREATE TRIGGER trg_version_hash
AFTER INSERT ON DOCUMENT_VERSION
FOR EACH ROW
BEGIN
    DECLARE v_count INT;

    -- how many versions does this document have now?
    SELECT COUNT(*) INTO v_count
    FROM DOCUMENT_VERSION
    WHERE Document_ID = NEW.Document_ID;

    -- version numbers must be 1, 2, 3 ... without gaps
    IF NEW.Version_No <> v_count THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Version number is not in order';
    END IF;

    -- copy the new hash to the DOCUMENT table
    UPDATE DOCUMENT
    SET File_Hash = NEW.File_Hash
    WHERE Document_ID = NEW.Document_ID;
END//
DELIMITER ;

-- ============================================================
-- TEST CALLS (same as the ones in the report)
-- ============================================================
SELECT fn_case_age_days(1) AS age_case_1, fn_case_age_days(99) AS unknown_case;
SELECT fn_is_valid_hash(SHA2('hello', 256)) AS good_hash, fn_is_valid_hash('abc123') AS too_short;

CALL sp_case_summary(@total);
SELECT @total AS cases_checked;

CALL sp_add_case('CASE-2026-004', 'Cyber Fraud', 'Fake job offer scam', '2026-12-01', 'High', 1, @cid, @msg);
SELECT @cid AS new_case_id, @msg AS message;
CALL sp_add_case('CASE-2026-001', 'Theft', 'Same number again', '2026-12-04', 'Low', 1, @cid, @msg);
SELECT @cid AS new_case_id, @msg AS message;

CALL sp_add_version(4, SHA2('FIR_003 v2', 256), 'vault/case3/fir_003_v2.pdf', 2, @ver, @msg);
SELECT @ver AS version_no, @msg AS message;
CALL sp_add_version(4, 'abc123', 'vault/case3/x.pdf', 2, @ver, @msg);
SELECT @ver AS version_no, @msg AS message;

INSERT INTO ACCESS_PERMISSION (User_ID, Case_ID, Permission_Level, Granted_At, Expires_At)
VALUES (4, 2, 'View', '2026-06-01 10:00:00', '2026-11-30 23:59:59');
CALL sp_remove_expired_access(@removed);
SELECT @removed AS rows_removed;

-- trigger 1: this must give an error
UPDATE CASES SET Status = 'Open' WHERE Case_ID = 2;
-- trigger 2: this must give an error (version 7 is a gap)
INSERT INTO DOCUMENT_VERSION (Document_ID, Version_No, File_Hash, Storage_Ref, Uploaded_By)
VALUES (1, 7, SHA2('FIR_001 v7', 256), 'vault/case1/fir_001_v7.pdf', 1);

-- ===== Phase 4, Section 6: transactions =====
START TRANSACTION;
UPDATE CASE_OFFICER SET Unassigned_Date = '2026-12-16'
WHERE Case_ID = 3 AND Officer_ID = 2;
INSERT INTO CASE_OFFICER VALUES (3, 1, 'Lead Investigator', '2026-12-16', NULL);
COMMIT;

-- Example 2: the INSERT fails (error 1452), so run the ROLLBACK line after it to undo the UPDATE
START TRANSACTION;
UPDATE CASES SET Priority = 'Critical' WHERE Case_ID = 1;
INSERT INTO EVIDENCE VALUES (9, 99, 'Digital', 'No such case', NOW(), 1, 'vault/x',
                            SHA2('x', 256), 'Collected');
ROLLBACK;

