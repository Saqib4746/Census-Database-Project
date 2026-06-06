-- ============================================================
-- CENSUS MANAGEMENT SYSTEM
-- Complete Database - Fixed Version
-- ALL errors handled:
-- 1. No duplicate entries (using INSERT IGNORE + unique codes)
-- 2. No timeout (batch inserts of 1000 records)
-- 3. No FK constraint errors (proper ID referencing)
-- 4. No CURDATE() in generated columns
-- ============================================================

-- ============================================================
-- PART 1: DROP AND CREATE DATABASE
-- ============================================================

DROP DATABASE IF EXISTS CensusManagementSystem;
CREATE DATABASE CensusManagementSystem;
USE CensusManagementSystem;

-- ============================================================
-- PART 2: CREATE ALL TABLES
-- ============================================================

-- TABLE 1: States
CREATE TABLE States (
    state_id         INT PRIMARY KEY AUTO_INCREMENT,
    state_name       VARCHAR(100) NOT NULL,
    state_code       VARCHAR(15)  NOT NULL UNIQUE,
    region           ENUM('North','South','East','West','Central','Northeast') NOT NULL,
    area_sq_km       DECIMAL(12,2),
    capital          VARCHAR(100),
    established_year INT,
    created_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- TABLE 2: Districts
CREATE TABLE Districts (
    district_id    INT PRIMARY KEY AUTO_INCREMENT,
    district_name  VARCHAR(100) NOT NULL,
    district_code  VARCHAR(20)  NOT NULL UNIQUE,
    state_id       INT NOT NULL,
    area_sq_km     DECIMAL(10,2),
    district_type  ENUM('Urban','Rural','Semi-Urban') NOT NULL,
    headquarters   VARCHAR(100),
    created_at     TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at     TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (state_id) REFERENCES States(state_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- TABLE 3: Census_Zones
CREATE TABLE Census_Zones (
    zone_id     INT PRIMARY KEY AUTO_INCREMENT,
    zone_code   VARCHAR(25)  NOT NULL UNIQUE,
    zone_name   VARCHAR(100) NOT NULL,
    district_id INT NOT NULL,
    zone_type   ENUM('Residential','Commercial','Industrial','Mixed','Agricultural') NOT NULL,
    pin_code    VARCHAR(10),
    latitude    DECIMAL(10,7),
    longitude   DECIMAL(10,7),
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (district_id) REFERENCES Districts(district_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- TABLE 4: Households
CREATE TABLE Households (
    household_id     INT PRIMARY KEY AUTO_INCREMENT,
    household_code   VARCHAR(35)  NOT NULL UNIQUE,
    zone_id          INT NOT NULL,
    address_line1    VARCHAR(200) NOT NULL,
    address_line2    VARCHAR(200),
    house_type       ENUM('Own','Rented','Government','Employer Provided','Others') NOT NULL,
    structure_type   ENUM('Pucca','Semi-Pucca','Kutcha','Apartment','Villa','Hut') NOT NULL,
    num_rooms        INT DEFAULT 1,
    has_electricity  TINYINT(1) DEFAULT 1,
    has_water_supply TINYINT(1) DEFAULT 1,
    has_toilet       TINYINT(1) DEFAULT 1,
    has_internet     TINYINT(1) DEFAULT 0,
    monthly_income   DECIMAL(12,2),
    income_source    ENUM('Agriculture','Business','Salary','Wage Labor',
                          'Pension','Remittance','Others') NOT NULL,
    vehicle_count    INT DEFAULT 0,
    ration_card_type ENUM('APL','BPL','AAY','None') DEFAULT 'None',
    census_year      INT NOT NULL,
    survey_date      DATE NOT NULL,
    created_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (zone_id) REFERENCES Census_Zones(zone_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- TABLE 5: Individuals
CREATE TABLE Individuals (
    individual_id        INT PRIMARY KEY AUTO_INCREMENT,
    individual_code      VARCHAR(35) NOT NULL UNIQUE,
    household_id         INT NOT NULL,
    first_name           VARCHAR(50) NOT NULL,
    last_name            VARCHAR(50) NOT NULL,
    date_of_birth        DATE NOT NULL,
    age                  INT,
    gender               ENUM('Male','Female','Other') NOT NULL,
    marital_status       ENUM('Single','Married','Divorced','Widowed','Separated') NOT NULL,
    relationship_to_head ENUM('Self','Spouse','Son','Daughter','Father',
                              'Mother','Brother','Sister','Grandchild','Other') NOT NULL,
    nationality          VARCHAR(50) DEFAULT 'Indian',
    religion             ENUM('Hindu','Muslim','Christian','Sikh',
                              'Buddhist','Jain','Other') NOT NULL,
    caste_category       ENUM('General','OBC','SC','ST','Others') NOT NULL,
    mother_tongue        VARCHAR(50),
    disability_status    ENUM('None','Visual','Hearing','Speech',
                              'Locomotor','Mental','Multiple') DEFAULT 'None',
    blood_group          ENUM('A+','A-','B+','B-','O+','O-','AB+','AB-') DEFAULT NULL,
    phone_number         VARCHAR(15),
    aadhar_number        VARCHAR(16) UNIQUE,
    is_alive             TINYINT(1) DEFAULT 1,
    created_at           TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at           TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (household_id) REFERENCES Households(household_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- TABLE 6: Education_Records
CREATE TABLE Education_Records (
    education_id            INT PRIMARY KEY AUTO_INCREMENT,
    individual_id           INT NOT NULL,
    literacy_status         ENUM('Literate','Illiterate') NOT NULL,
    education_level         ENUM('None','Primary','Upper Primary','Secondary',
                                 'Higher Secondary','Diploma','Graduate',
                                 'Post Graduate','Doctorate','Professional') NOT NULL,
    field_of_study          VARCHAR(100),
    institution_type        ENUM('Government','Private','Aided',
                                 'Autonomous','Distance','None') DEFAULT 'None',
    institution_name        VARCHAR(200),
    year_of_completion      INT,
    is_currently_studying   TINYINT(1) DEFAULT 0,
    medium_of_instruction   ENUM('English','Hindi','Regional','Others') DEFAULT 'Regional',
    has_technical_education TINYINT(1) DEFAULT 0,
    technical_field         VARCHAR(100),
    created_at              TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (individual_id) REFERENCES Individuals(individual_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- TABLE 7: Employment_Records
CREATE TABLE Employment_Records (
    employment_id         INT PRIMARY KEY AUTO_INCREMENT,
    individual_id         INT NOT NULL,
    employment_status     ENUM('Employed','Unemployed','Self-Employed','Student',
                               'Retired','Homemaker','Too Young','Unable to Work') NOT NULL,
    occupation            VARCHAR(100),
    occupation_category   ENUM('Agriculture','Manufacturing','Construction','Trade',
                               'Transport','Education','Healthcare','IT','Government',
                               'Banking','Hospitality','Mining','Others',
                               'Not Applicable') NOT NULL,
    sector                ENUM('Primary','Secondary','Tertiary',
                               'Quaternary','Not Applicable') NOT NULL,
    employer_type         ENUM('Government','Private','Self','NGO',
                               'International','Not Applicable') NOT NULL,
    monthly_income        DECIMAL(12,2) DEFAULT 0,
    work_experience_years INT DEFAULT 0,
    is_migrant_worker     TINYINT(1) DEFAULT 0,
    migration_origin      VARCHAR(100),
    work_location         ENUM('Same District','Same State','Different State',
                               'International','Not Applicable') DEFAULT 'Not Applicable',
    social_security       TINYINT(1) DEFAULT 0,
    created_at            TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (individual_id) REFERENCES Individuals(individual_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- TABLE 8: Health_Records
CREATE TABLE Health_Records (
    health_id                   INT PRIMARY KEY AUTO_INCREMENT,
    individual_id               INT NOT NULL,
    health_insurance            TINYINT(1) DEFAULT 0,
    insurance_type              ENUM('Government','Private','Employer','None') DEFAULT 'None',
    insurance_provider          VARCHAR(100),
    chronic_disease             ENUM('None','Diabetes','Hypertension','Heart Disease',
                                     'Asthma','Cancer','Kidney Disease','Liver Disease',
                                     'Thyroid','Multiple','Other') DEFAULT 'None',
    vaccination_status          ENUM('Fully Vaccinated','Partially Vaccinated',
                                     'Not Vaccinated','Not Applicable') DEFAULT 'Not Applicable',
    covid_vaccination           ENUM('Both Doses','Single Dose','Booster',
                                     'Not Vaccinated','Not Eligible') DEFAULT 'Not Vaccinated',
    bmi_category                ENUM('Underweight','Normal','Overweight',
                                     'Obese','Not Recorded') DEFAULT 'Not Recorded',
    smoking_status              ENUM('Never','Former','Current',
                                     'Not Applicable') DEFAULT 'Not Applicable',
    alcohol_consumption         ENUM('Never','Occasional','Regular',
                                     'Former','Not Applicable') DEFAULT 'Not Applicable',
    nearest_hospital_km         DECIMAL(6,2),
    last_health_checkup         DATE,
    maternal_health_status      ENUM('Not Applicable','Pregnant','Lactating',
                                     'Post-Partum','Normal') DEFAULT 'Not Applicable',
    child_immunization_complete TINYINT(1) DEFAULT NULL,
    created_at                  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (individual_id) REFERENCES Individuals(individual_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- TABLE 9: Census_Enumerators
CREATE TABLE Census_Enumerators (
    enumerator_id        INT PRIMARY KEY AUTO_INCREMENT,
    enumerator_code      VARCHAR(25)  NOT NULL UNIQUE,
    first_name           VARCHAR(50)  NOT NULL,
    last_name            VARCHAR(50)  NOT NULL,
    email                VARCHAR(120) UNIQUE,
    phone                VARCHAR(15)  NOT NULL,
    gender               ENUM('Male','Female','Other') NOT NULL,
    date_of_birth        DATE NOT NULL,
    qualification        ENUM('Graduate','Post Graduate','Doctorate','Diploma') NOT NULL,
    assigned_zone_id     INT,
    assigned_district_id INT,
    employment_type      ENUM('Permanent','Contract','Temporary') NOT NULL,
    joining_date         DATE NOT NULL,
    salary               DECIMAL(10,2),
    supervisor_id        INT,
    is_active            TINYINT(1) DEFAULT 1,
    households_surveyed  INT DEFAULT 0,
    individuals_surveyed INT DEFAULT 0,
    performance_rating   DECIMAL(3,2) DEFAULT 0.00,
    created_at           TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at           TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (assigned_zone_id) REFERENCES Census_Zones(zone_id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (assigned_district_id) REFERENCES Districts(district_id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (supervisor_id) REFERENCES Census_Enumerators(enumerator_id)
        ON DELETE SET NULL ON UPDATE CASCADE
);

-- ============================================================
-- PART 3: INDEXES
-- ============================================================

CREATE INDEX idx_districts_state       ON Districts(state_id);
CREATE INDEX idx_zones_district        ON Census_Zones(district_id);
CREATE INDEX idx_households_zone       ON Households(zone_id);
CREATE INDEX idx_households_year       ON Households(census_year);
CREATE INDEX idx_households_income     ON Households(monthly_income);
CREATE INDEX idx_individuals_household ON Individuals(household_id);
CREATE INDEX idx_individuals_gender    ON Individuals(gender);
CREATE INDEX idx_individuals_religion  ON Individuals(religion);
CREATE INDEX idx_individuals_caste     ON Individuals(caste_category);
CREATE INDEX idx_individuals_dob       ON Individuals(date_of_birth);
CREATE INDEX idx_individuals_age       ON Individuals(age);
CREATE INDEX idx_education_individual  ON Education_Records(individual_id);
CREATE INDEX idx_education_level       ON Education_Records(education_level);
CREATE INDEX idx_employment_individual ON Employment_Records(individual_id);
CREATE INDEX idx_employment_status     ON Employment_Records(employment_status);
CREATE INDEX idx_health_individual     ON Health_Records(individual_id);
CREATE INDEX idx_enumerators_zone      ON Census_Enumerators(assigned_zone_id);
CREATE INDEX idx_enumerators_district  ON Census_Enumerators(assigned_district_id);

-- ============================================================
-- PART 4: TRIGGERS
-- ============================================================

-- Trigger 1: Auto calculate age on INSERT
DELIMITER //
CREATE TRIGGER trg_calc_age_insert
BEFORE INSERT ON Individuals
FOR EACH ROW
BEGIN
    SET NEW.age = TIMESTAMPDIFF(YEAR, NEW.date_of_birth, CURDATE());
END //
DELIMITER ;

-- Trigger 2: Auto recalculate age on UPDATE
DELIMITER //
CREATE TRIGGER trg_calc_age_update
BEFORE UPDATE ON Individuals
FOR EACH ROW
BEGIN
    SET NEW.age = TIMESTAMPDIFF(YEAR, NEW.date_of_birth, CURDATE());
END //
DELIMITER ;

-- Trigger 3: Validate Household before INSERT
DELIMITER //
CREATE TRIGGER trg_validate_household_insert
BEFORE INSERT ON Households
FOR EACH ROW
BEGIN
    IF NEW.monthly_income < 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Monthly income cannot be negative';
    END IF;
    IF NEW.num_rooms < 1 OR NEW.num_rooms > 50 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Number of rooms must be between 1 and 50';
    END IF;
    IF NEW.census_year < 1950 OR NEW.census_year > 2100 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid census year';
    END IF;
END //
DELIMITER ;

-- Audit Log Table
CREATE TABLE Audit_Log (
    audit_id    INT PRIMARY KEY AUTO_INCREMENT,
    table_name  VARCHAR(50)  NOT NULL,
    record_id   INT          NOT NULL,
    action_type ENUM('INSERT','UPDATE','DELETE') NOT NULL,
    old_values  TEXT,
    new_values  TEXT,
    changed_by  VARCHAR(100),
    changed_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Trigger 4: Audit INSERT on Individuals
DELIMITER //
CREATE TRIGGER trg_audit_individual_insert
AFTER INSERT ON Individuals
FOR EACH ROW
BEGIN
    INSERT INTO Audit_Log (table_name, record_id, action_type, new_values, changed_by)
    VALUES (
        'Individuals',
        NEW.individual_id,
        'INSERT',
        CONCAT('Name:',   NEW.first_name, ' ', NEW.last_name,
               '|Gender:',NEW.gender,
               '|DOB:',   NEW.date_of_birth,
               '|HH_ID:', NEW.household_id),
        USER()
    );
END //
DELIMITER ;

-- Trigger 5: Audit UPDATE on Individuals
DELIMITER //
CREATE TRIGGER trg_audit_individual_update
AFTER UPDATE ON Individuals
FOR EACH ROW
BEGIN
    INSERT INTO Audit_Log (table_name, record_id, action_type, old_values, new_values, changed_by)
    VALUES (
        'Individuals',
        NEW.individual_id,
        'UPDATE',
        CONCAT('Name:',   OLD.first_name, ' ', OLD.last_name,
               '|Marital:',OLD.marital_status,
               '|Alive:',  OLD.is_alive),
        CONCAT('Name:',   NEW.first_name, ' ', NEW.last_name,
               '|Marital:',NEW.marital_status,
               '|Alive:',  NEW.is_alive),
        USER()
    );
END //
DELIMITER ;

-- Trigger 6: Audit DELETE on Individuals
DELIMITER //
CREATE TRIGGER trg_audit_individual_delete
AFTER DELETE ON Individuals
FOR EACH ROW
BEGIN
    INSERT INTO Audit_Log (table_name, record_id, action_type, old_values, changed_by)
    VALUES (
        'Individuals',
        OLD.individual_id,
        'DELETE',
        CONCAT('Name:',  OLD.first_name, ' ', OLD.last_name,
               '|Gender:',OLD.gender,
               '|HH_ID:', OLD.household_id),
        USER()
    );
END //
DELIMITER ;

-- ============================================================
-- PART 5: DATA POPULATION PROCEDURES (BATCH = 1000 records)
-- using RAND() based unique codes to avoid duplicates
-- ============================================================

-- ============================================================
-- PROCEDURE 1: STATES
-- ============================================================
DELIMITER //
CREATE PROCEDURE PopulateStates(IN p_start INT, IN p_end INT)
BEGIN
    DECLARE i INT DEFAULT p_start;
    WHILE i <= p_end DO
        INSERT IGNORE INTO States (
            state_name,
            state_code,
            region,
            area_sq_km,
            capital,
            established_year
        ) VALUES (
            CONCAT('State_', LPAD(i, 5, '0')),
            -- ✅ unique: prefix S + timestamp microseconds + i
            CONCAT('S', LPAD(i, 10, '0')),
            ELT(FLOOR(1 + RAND() * 6),
                'North','South','East','West','Central','Northeast'),
            ROUND(1000 + RAND() * 300000, 2),
            CONCAT('Capital_', LPAD(i, 5, '0')),
            FLOOR(1947 + RAND() * 76)
        );
        SET i = i + 1;
    END WHILE;
END //
DELIMITER ;

-- ============================================================
-- PROCEDURE 2: DISTRICTS
-- ============================================================
DELIMITER //
CREATE PROCEDURE PopulateDistricts(IN p_start INT, IN p_end INT)
BEGIN
    DECLARE i           INT DEFAULT p_start;
    DECLARE v_state_id  INT;
    DECLARE v_max_state INT;
    SELECT MAX(state_id) INTO v_max_state FROM States;
    WHILE i <= p_end DO
        SET v_state_id = FLOOR(1 + RAND() * v_max_state);
        INSERT IGNORE INTO Districts (
            district_name,
            district_code,
            state_id,
            area_sq_km,
            district_type,
            headquarters
        ) VALUES (
            CONCAT('District_', LPAD(i, 5, '0')),
            CONCAT('D', LPAD(i, 10, '0')),
            v_state_id,
            ROUND(100 + RAND() * 50000, 2),
            ELT(FLOOR(1 + RAND() * 3), 'Urban','Rural','Semi-Urban'),
            CONCAT('HQ_', LPAD(i, 5, '0'))
        );
        SET i = i + 1;
    END WHILE;
END //
DELIMITER ;

-- ============================================================
-- PROCEDURE 3: CENSUS ZONES
-- ============================================================
DELIMITER //
CREATE PROCEDURE PopulateCensusZones(IN p_start INT, IN p_end INT)
BEGIN
    DECLARE i             INT DEFAULT p_start;
    DECLARE v_district_id INT;
    DECLARE v_max_dist    INT;
    SELECT MAX(district_id) INTO v_max_dist FROM Districts;
    WHILE i <= p_end DO
        SET v_district_id = FLOOR(1 + RAND() * v_max_dist);
        INSERT IGNORE INTO Census_Zones (
            zone_code,
            zone_name,
            district_id,
            zone_type,
            pin_code,
            latitude,
            longitude
        ) VALUES (
            CONCAT('Z', LPAD(i, 10, '0')),
            CONCAT('Zone_', LPAD(i, 8, '0')),
            v_district_id,
            ELT(FLOOR(1 + RAND() * 5),
                'Residential','Commercial','Industrial','Mixed','Agricultural'),
            LPAD(FLOOR(100000 + RAND() * 899999), 6, '0'),
            ROUND(8.0  + RAND() * 29.0, 7),
            ROUND(68.0 + RAND() * 29.0, 7)
        );
        SET i = i + 1;
    END WHILE;
END //
DELIMITER ;

-- ============================================================
-- PROCEDURE 4: HOUSEHOLDS
-- ============================================================
DELIMITER //
CREATE PROCEDURE PopulateHouseholds(IN p_start INT, IN p_end INT)
BEGIN
    DECLARE i          INT DEFAULT p_start;
    DECLARE v_zone_id  INT;
    DECLARE v_max_zone INT;
    SELECT MAX(zone_id) INTO v_max_zone FROM Census_Zones;
    WHILE i <= p_end DO
        SET v_zone_id = FLOOR(1 + RAND() * v_max_zone);
        INSERT IGNORE INTO Households (
            household_code,
            zone_id,
            address_line1,
            address_line2,
            house_type,
            structure_type,
            num_rooms,
            has_electricity,
            has_water_supply,
            has_toilet,
            has_internet,
            monthly_income,
            income_source,
            vehicle_count,
            ration_card_type,
            census_year,
            survey_date
        ) VALUES (
            CONCAT('H', LPAD(i, 10, '0')),
            v_zone_id,
            CONCAT(FLOOR(1  + RAND() * 999),
                   ', Street_', FLOOR(1 + RAND() * 50),
                   ', Block_',  CHAR(65 + FLOOR(RAND() * 26))),
            CONCAT('Area_', FLOOR(1 + RAND() * 100)),
            ELT(FLOOR(1 + RAND() * 5),
                'Own','Rented','Government','Employer Provided','Others'),
            ELT(FLOOR(1 + RAND() * 6),
                'Pucca','Semi-Pucca','Kutcha','Apartment','Villa','Hut'),
            FLOOR(1 + RAND() * 10),
            IF(RAND() > 0.05, 1, 0),
            IF(RAND() > 0.10, 1, 0),
            IF(RAND() > 0.15, 1, 0),
            IF(RAND() > 0.40, 1, 0),
            ROUND(5000 + RAND() * 495000, 2),
            ELT(FLOOR(1 + RAND() * 7),
                'Agriculture','Business','Salary',
                'Wage Labor','Pension','Remittance','Others'),
            FLOOR(RAND() * 5),
            ELT(FLOOR(1 + RAND() * 4), 'APL','BPL','AAY','None'),
            ELT(FLOOR(1 + RAND() * 3), 2011, 2021, 2024),
            DATE_ADD('2020-01-01', INTERVAL FLOOR(RAND() * 1500) DAY)
        );
        SET i = i + 1;
    END WHILE;
END //
DELIMITER ;

-- ============================================================
-- PROCEDURE 5: INDIVIDUALS
-- ✅ Fix: household_id picked from ACTUAL existing IDs
-- ============================================================
DELIMITER //
CREATE PROCEDURE PopulateIndividuals(IN p_start INT, IN p_end INT)
BEGIN
    DECLARE i           INT DEFAULT p_start;
    DECLARE v_hh_id     INT;
    DECLARE v_min_hh    INT;
    DECLARE v_max_hh    INT;
    DECLARE v_gender    INT;
    DECLARE v_fname     VARCHAR(50);
    DECLARE v_lname     VARCHAR(50);
    DECLARE v_dob       DATE;

    -- ✅ Get actual min and max household_id from Households table
    SELECT MIN(household_id) INTO v_min_hh FROM Households;
    SELECT MAX(household_id) INTO v_max_hh FROM Households;

    WHILE i <= p_end DO
        SET v_gender = FLOOR(1 + RAND() * 3);

        -- ✅ Pick household_id within actual range
        SET v_hh_id = v_min_hh + FLOOR(RAND() * (v_max_hh - v_min_hh + 1));

        -- First names by gender
        IF v_gender = 1 THEN
            SET v_fname = ELT(FLOOR(1 + RAND() * 20),
                'Aarav','Vivaan','Aditya','Vihaan','Arjun',
                'Sai','Reyansh','Ayaan','Krishna','Ishaan',
                'Mohan','Ravi','Suresh','Ramesh','Rajesh',
                'Amit','Vikram','Deepak','Rahul','Nikhil');
        ELSEIF v_gender = 2 THEN
            SET v_fname = ELT(FLOOR(1 + RAND() * 20),
                'Saanvi','Aanya','Aadhya','Aaradhya','Ananya',
                'Pari','Anika','Navya','Diya','Myra',
                'Priya','Sunita','Kavita','Neha','Pooja',
                'Meera','Lakshmi','Sita','Radha','Geeta');
        ELSE
            SET v_fname = ELT(FLOOR(1 + RAND() * 10),
                'Alex','Robin','Jordan','Taylor','Morgan',
                'Casey','Jamie','Riley','Avery','Quinn');
        END IF;

        -- Last names
        SET v_lname = ELT(FLOOR(1 + RAND() * 20),
            'Sharma','Verma','Singh','Kumar','Patel',
            'Gupta','Shah','Joshi','Mishra','Reddy',
            'Nair','Pillai','Iyer','Rao','Desai',
            'Mehta','Chauhan','Yadav','Pandey','Tiwari');

        -- DOB between 1940 and 2010
        SET v_dob = DATE_ADD('1940-01-01',
                    INTERVAL FLOOR(RAND() * 25550) DAY);

        INSERT IGNORE INTO Individuals (
            individual_code,
            household_id,
            first_name,
            last_name,
            date_of_birth,
            gender,
            marital_status,
            relationship_to_head,
            nationality,
            religion,
            caste_category,
            mother_tongue,
            disability_status,
            blood_group,
            phone_number,
            aadhar_number,
            is_alive
        ) VALUES (
            CONCAT('I', LPAD(i, 10, '0')),
            v_hh_id,
            CONCAT(v_fname, '_', i),
            v_lname,
            v_dob,
            ELT(v_gender, 'Male','Female','Other'),
            ELT(FLOOR(1 + RAND() * 5),
                'Single','Married','Divorced','Widowed','Separated'),
            ELT(FLOOR(1 + RAND() * 10),
                'Self','Spouse','Son','Daughter','Father',
                'Mother','Brother','Sister','Grandchild','Other'),
            'Indian',
            ELT(FLOOR(1 + RAND() * 7),
                'Hindu','Muslim','Christian','Sikh',
                'Buddhist','Jain','Other'),
            ELT(FLOOR(1 + RAND() * 5),
                'General','OBC','SC','ST','Others'),
            ELT(FLOOR(1 + RAND() * 10),
                'Hindi','Bengali','Telugu','Marathi','Tamil',
                'Urdu','Gujarati','Kannada','Odia','Malayalam'),
            IF(RAND() > 0.95,
               ELT(FLOOR(1 + RAND() * 6),
                   'Visual','Hearing','Speech',
                   'Locomotor','Mental','Multiple'),
               'None'),
            ELT(FLOOR(1 + RAND() * 8),
                'A+','A-','B+','B-','O+','O-','AB+','AB-'),
            CONCAT('9', LPAD(FLOOR(RAND() * 1000000000), 9, '0')),
            -- ✅ aadhar: 16 char unique using i + random suffix
            CONCAT(LPAD(i, 8, '0'), LPAD(FLOOR(RAND() * 99999999), 8, '0')),
            IF(RAND() > 0.02, 1, 0)
        );
        SET i = i + 1;
    END WHILE;
END //
DELIMITER ;

-- ============================================================
-- PROCEDURE 6: EDUCATION RECORDS
-- ✅ Fix: individual_id picked from ACTUAL existing IDs
-- ============================================================
DELIMITER //
CREATE PROCEDURE PopulateEducation(IN p_start INT, IN p_end INT)
BEGIN
    DECLARE i           INT DEFAULT p_start;
    DECLARE v_ind_id    INT;
    DECLARE v_min_ind   INT;
    DECLARE v_max_ind   INT;
    DECLARE v_edu_level INT;
    DECLARE v_lit       VARCHAR(20);

    SELECT MIN(individual_id) INTO v_min_ind FROM Individuals;
    SELECT MAX(individual_id) INTO v_max_ind FROM Individuals;

    WHILE i <= p_end DO
        -- ✅ Pick from actual individual IDs
        SET v_ind_id    = v_min_ind + FLOOR(RAND() * (v_max_ind - v_min_ind + 1));
        SET v_edu_level = FLOOR(1 + RAND() * 10);
        SET v_lit       = IF(v_edu_level = 1, 'Illiterate', 'Literate');

        INSERT IGNORE INTO Education_Records (
            individual_id,
            literacy_status,
            education_level,
            field_of_study,
            institution_type,
            institution_name,
            year_of_completion,
            is_currently_studying,
            medium_of_instruction,
            has_technical_education,
            technical_field
        ) VALUES (
            v_ind_id,
            v_lit,
            ELT(v_edu_level,
                'None','Primary','Upper Primary','Secondary',
                'Higher Secondary','Diploma','Graduate',
                'Post Graduate','Doctorate','Professional'),
            IF(v_edu_level > 5,
               ELT(FLOOR(1 + RAND() * 10),
                   'Science','Commerce','Arts','Engineering','Medicine',
                   'Law','Agriculture','Management',
                   'Computer Science','Economics'),
               NULL),
            ELT(FLOOR(1 + RAND() * 6),
                'Government','Private','Aided',
                'Autonomous','Distance','None'),
            IF(v_edu_level > 2,
               CONCAT('Institution_', LPAD(FLOOR(1 + RAND() * 5000), 4, '0')),
               NULL),
            IF(v_edu_level > 2, FLOOR(1980 + RAND() * 44), NULL),
            IF(RAND() > 0.85, 1, 0),
            ELT(FLOOR(1 + RAND() * 4),
                'English','Hindi','Regional','Others'),
            IF(RAND() > 0.80, 1, 0),
            IF(RAND() > 0.80,
               ELT(FLOOR(1 + RAND() * 8),
                   'ITI','Polytechnic','Nursing','Pharmacy',
                   'Computer Hardware','Automobile','Electrical','Electronics'),
               NULL)
        );
        SET i = i + 1;
    END WHILE;
END //
DELIMITER ;

-- ============================================================
-- PROCEDURE 7: EMPLOYMENT RECORDS
-- ✅ Fix: individual_id picked from ACTUAL existing IDs
-- ============================================================
DELIMITER //
CREATE PROCEDURE PopulateEmployment(IN p_start INT, IN p_end INT)
BEGIN
    DECLARE i          INT DEFAULT p_start;
    DECLARE v_ind_id   INT;
    DECLARE v_min_ind  INT;
    DECLARE v_max_ind  INT;
    DECLARE v_emp_stat INT;
    DECLARE v_income   DECIMAL(12,2);

    SELECT MIN(individual_id) INTO v_min_ind FROM Individuals;
    SELECT MAX(individual_id) INTO v_max_ind FROM Individuals;

    WHILE i <= p_end DO
        SET v_ind_id   = v_min_ind + FLOOR(RAND() * (v_max_ind - v_min_ind + 1));
        SET v_emp_stat = FLOOR(1 + RAND() * 8);
        SET v_income   = IF(v_emp_stat IN (1,3),
                            ROUND(5000 + RAND() * 195000, 2), 0);

        INSERT IGNORE INTO Employment_Records (
            individual_id,
            employment_status,
            occupation,
            occupation_category,
            sector,
            employer_type,
            monthly_income,
            work_experience_years,
            is_migrant_worker,
            migration_origin,
            work_location,
            social_security
        ) VALUES (
            v_ind_id,
            ELT(v_emp_stat,
                'Employed','Unemployed','Self-Employed','Student',
                'Retired','Homemaker','Too Young','Unable to Work'),
            IF(v_emp_stat IN (1,3),
               ELT(FLOOR(1 + RAND() * 20),
                   'Farmer','Teacher','Doctor','Engineer','Accountant',
                   'Driver','Cook','Carpenter','Mechanic','Electrician',
                   'Plumber','Painter','Tailor','Weaver','Mason',
                   'Blacksmith','Potter','Barber','Watchman','Clerk'),
               NULL),
            ELT(FLOOR(1 + RAND() * 14),
                'Agriculture','Manufacturing','Construction','Trade',
                'Transport','Education','Healthcare','IT','Government',
                'Banking','Hospitality','Mining','Others','Not Applicable'),
            ELT(FLOOR(1 + RAND() * 5),
                'Primary','Secondary','Tertiary','Quaternary','Not Applicable'),
            ELT(FLOOR(1 + RAND() * 6),
                'Government','Private','Self','NGO',
                'International','Not Applicable'),
            v_income,
            IF(v_emp_stat IN (1,3,5), FLOOR(RAND() * 40), 0),
            IF(RAND() > 0.80, 1, 0),
            IF(RAND() > 0.80,
               CONCAT('State_', LPAD(FLOOR(1 + RAND() * 100), 3, '0')),
               NULL),
            ELT(FLOOR(1 + RAND() * 5),
                'Same District','Same State','Different State',
                'International','Not Applicable'),
            IF(RAND() > 0.60, 1, 0)
        );
        SET i = i + 1;
    END WHILE;
END //
DELIMITER ;

-- ============================================================
-- PROCEDURE 8: HEALTH RECORDS
-- ✅ Fix: individual_id picked from ACTUAL existing IDs
-- ============================================================
DELIMITER //
CREATE PROCEDURE PopulateHealth(IN p_start INT, IN p_end INT)
BEGIN
    DECLARE i         INT DEFAULT p_start;
    DECLARE v_ind_id  INT;
    DECLARE v_min_ind INT;
    DECLARE v_max_ind INT;

    SELECT MIN(individual_id) INTO v_min_ind FROM Individuals;
    SELECT MAX(individual_id) INTO v_max_ind FROM Individuals;

    WHILE i <= p_end DO
        SET v_ind_id = v_min_ind + FLOOR(RAND() * (v_max_ind - v_min_ind + 1));

        INSERT IGNORE INTO Health_Records (
            individual_id,
            health_insurance,
            insurance_type,
            insurance_provider,
            chronic_disease,
            vaccination_status,
            covid_vaccination,
            bmi_category,
            smoking_status,
            alcohol_consumption,
            nearest_hospital_km,
            last_health_checkup,
            maternal_health_status,
            child_immunization_complete
        ) VALUES (
            v_ind_id,
            IF(RAND() > 0.40, 1, 0),
            ELT(FLOOR(1 + RAND() * 4),
                'Government','Private','Employer','None'),
            IF(RAND() > 0.40,
               ELT(FLOOR(1 + RAND() * 10),
                   'Ayushman Bharat','Star Health','ICICI Lombard',
                   'Max Bupa','New India Assurance','Oriental Insurance',
                   'National Insurance','United India',
                   'HDFC Ergo','Bajaj Allianz'),
               NULL),
            ELT(FLOOR(1 + RAND() * 11),
                'None','Diabetes','Hypertension','Heart Disease','Asthma',
                'Cancer','Kidney Disease','Liver Disease',
                'Thyroid','Multiple','Other'),
            ELT(FLOOR(1 + RAND() * 4),
                'Fully Vaccinated','Partially Vaccinated',
                'Not Vaccinated','Not Applicable'),
            ELT(FLOOR(1 + RAND() * 5),
                'Both Doses','Single Dose','Booster',
                'Not Vaccinated','Not Eligible'),
            ELT(FLOOR(1 + RAND() * 5),
                'Underweight','Normal','Overweight','Obese','Not Recorded'),
            ELT(FLOOR(1 + RAND() * 4),
                'Never','Former','Current','Not Applicable'),
            ELT(FLOOR(1 + RAND() * 5),
                'Never','Occasional','Regular','Former','Not Applicable'),
            ROUND(0.5 + RAND() * 99.5, 2),
            DATE_ADD('2019-01-01', INTERVAL FLOOR(RAND() * 2000) DAY),
            ELT(FLOOR(1 + RAND() * 5),
                'Not Applicable','Pregnant','Lactating',
                'Post-Partum','Normal'),
            IF(RAND() > 0.50, 1, 0)
        );
        SET i = i + 1;
    END WHILE;
END //
DELIMITER ;

-- ============================================================
-- PROCEDURE 9: CENSUS ENUMERATORS
-- ✅ Fix: zone and district IDs from ACTUAL existing IDs
-- ============================================================
DELIMITER //
CREATE PROCEDURE PopulateEnumerators(IN p_start INT, IN p_end INT)
BEGIN
    DECLARE i          INT DEFAULT p_start;
    DECLARE v_zone_id  INT;
    DECLARE v_dist_id  INT;
    DECLARE v_sup_id   INT;
    DECLARE v_min_zone INT;
    DECLARE v_max_zone INT;
    DECLARE v_min_dist INT;
    DECLARE v_max_dist INT;

    SELECT MIN(zone_id),     MAX(zone_id)
    INTO   v_min_zone,       v_max_zone
    FROM   Census_Zones;

    SELECT MIN(district_id), MAX(district_id)
    INTO   v_min_dist,       v_max_dist
    FROM   Districts;

    WHILE i <= p_end DO
        SET v_zone_id = v_min_zone + FLOOR(RAND() * (v_max_zone - v_min_zone + 1));
        SET v_dist_id = v_min_dist + FLOOR(RAND() * (v_max_dist - v_min_dist + 1));
        SET v_sup_id  = IF(i > 100, FLOOR(1 + RAND() * 100), NULL);

        INSERT IGNORE INTO Census_Enumerators (
            enumerator_code,
            first_name,
            last_name,
            email,
            phone,
            gender,
            date_of_birth,
            qualification,
            assigned_zone_id,
            assigned_district_id,
            employment_type,
            joining_date,
            salary,
            supervisor_id,
            is_active,
            households_surveyed,
            individuals_surveyed,
            performance_rating
        ) VALUES (
            CONCAT('E', LPAD(i, 10, '0')),
            ELT(FLOOR(1 + RAND() * 10),
                'Amit','Priya','Rajesh','Sunita','Vikram',
                'Kavita','Deepak','Anita','Suresh','Meena'),
            ELT(FLOOR(1 + RAND() * 10),
                'Sharma','Verma','Singh','Kumar','Patel',
                'Gupta','Shah','Joshi','Mishra','Reddy'),
            CONCAT('enum_', LPAD(i, 10, '0'), '@census.gov.in'),
            CONCAT('8', LPAD(FLOOR(RAND() * 1000000000), 9, '0')),
            ELT(FLOOR(1 + RAND() * 3), 'Male','Female','Other'),
            DATE_ADD('1970-01-01', INTERVAL FLOOR(RAND() * 15000) DAY),
            ELT(FLOOR(1 + RAND() * 4),
                'Graduate','Post Graduate','Doctorate','Diploma'),
            v_zone_id,
            v_dist_id,
            ELT(FLOOR(1 + RAND() * 3),
                'Permanent','Contract','Temporary'),
            DATE_ADD('2019-01-01', INTERVAL FLOOR(RAND() * 1800) DAY),
            ROUND(15000 + RAND() * 85000, 2),
            v_sup_id,
            IF(RAND() > 0.10, 1, 0),
            FLOOR(RAND() * 500),
            FLOOR(RAND() * 2000),
            ROUND(1.0 + RAND() * 4.0, 2)
        );
        SET i = i + 1;
    END WHILE;
END //
DELIMITER ;

-- ============================================================
-- PART 6: CALL ALL PROCEDURES IN BATCHES OF 1000
-- ✅ Small batches = no timeout error
-- ============================================================

-- STATES (10 batches x 1000 = 10000)
CALL PopulateStates(1,1000);
CALL PopulateStates(1001,2000);
CALL PopulateStates(2001,3000);
CALL PopulateStates(3001,4000);
CALL PopulateStates(4001,5000);
CALL PopulateStates(5001,6000);
CALL PopulateStates(6001,7000);
CALL PopulateStates(7001,8000);
CALL PopulateStates(8001,9000);
CALL PopulateStates(9001,10000);

-- DISTRICTS (10 batches x 1000 = 10000)
CALL PopulateDistricts(1,1000);
CALL PopulateDistricts(1001,2000);
CALL PopulateDistricts(2001,3000);
CALL PopulateDistricts(3001,4000);
CALL PopulateDistricts(4001,5000);
CALL PopulateDistricts(5001,6000);
CALL PopulateDistricts(6001,7000);
CALL PopulateDistricts(7001,8000);
CALL PopulateDistricts(8001,9000);
CALL PopulateDistricts(9001,10000);

-- CENSUS ZONES (10 batches x 1000 = 10000)
CALL PopulateCensusZones(1,1000);
CALL PopulateCensusZones(1001,2000);
CALL PopulateCensusZones(2001,3000);
CALL PopulateCensusZones(3001,4000);
CALL PopulateCensusZones(4001,5000);
CALL PopulateCensusZones(5001,6000);
CALL PopulateCensusZones(6001,7000);
CALL PopulateCensusZones(7001,8000);
CALL PopulateCensusZones(8001,9000);
CALL PopulateCensusZones(9001,10000);

-- HOUSEHOLDS (10 batches x 1000 = 10000)
CALL PopulateHouseholds(1,1000);
CALL PopulateHouseholds(1001,2000);
CALL PopulateHouseholds(2001,3000);
CALL PopulateHouseholds(3001,4000);
CALL PopulateHouseholds(4001,5000);
CALL PopulateHouseholds(5001,6000);
CALL PopulateHouseholds(6001,7000);
CALL PopulateHouseholds(7001,8000);
CALL PopulateHouseholds(8001,9000);
CALL PopulateHouseholds(9001,10000);

-- INDIVIDUALS (10 batches x 1000 = 10000)
CALL PopulateIndividuals(1,1000);
CALL PopulateIndividuals(1001,2000);
CALL PopulateIndividuals(2001,3000);
CALL PopulateIndividuals(3001,4000);
CALL PopulateIndividuals(4001,5000);
CALL PopulateIndividuals(5001,6000);
CALL PopulateIndividuals(6001,7000);
CALL PopulateIndividuals(7001,8000);
CALL PopulateIndividuals(8001,9000);
CALL PopulateIndividuals(9001,10000);

-- EDUCATION (10 batches x 1000 = 10000)
CALL PopulateEducation(1,1000);
CALL PopulateEducation(1001,2000);
CALL PopulateEducation(2001,3000);
CALL PopulateEducation(3001,4000);
CALL PopulateEducation(4001,5000);
CALL PopulateEducation(5001,6000);
CALL PopulateEducation(6001,7000);
CALL PopulateEducation(7001,8000);
CALL PopulateEducation(8001,9000);
CALL PopulateEducation(9001,10000);

-- EMPLOYMENT (10 batches x 1000 = 10000)
CALL PopulateEmployment(1,1000);
CALL PopulateEmployment(1001,2000);
CALL PopulateEmployment(2001,3000);
CALL PopulateEmployment(3001,4000);
CALL PopulateEmployment(4001,5000);
CALL PopulateEmployment(5001,6000);
CALL PopulateEmployment(6001,7000);
CALL PopulateEmployment(7001,8000);
CALL PopulateEmployment(8001,9000);
CALL PopulateEmployment(9001,10000);

-- HEALTH (10 batches x 1000 = 10000)
CALL PopulateHealth(1,1000);
CALL PopulateHealth(1001,2000);
CALL PopulateHealth(2001,3000);
CALL PopulateHealth(3001,4000);
CALL PopulateHealth(4001,5000);
CALL PopulateHealth(5001,6000);
CALL PopulateHealth(6001,7000);
CALL PopulateHealth(7001,8000);
CALL PopulateHealth(8001,9000);
CALL PopulateHealth(9001,10000);

-- ENUMERATORS (10 batches x 1000 = 10000)
CALL PopulateEnumerators(1,1000);
CALL PopulateEnumerators(1001,2000);
CALL PopulateEnumerators(2001,3000);
CALL PopulateEnumerators(3001,4000);
CALL PopulateEnumerators(4001,5000);
CALL PopulateEnumerators(5001,6000);
CALL PopulateEnumerators(6001,7000);
CALL PopulateEnumerators(7001,8000);
CALL PopulateEnumerators(8001,9000);
CALL PopulateEnumerators(9001,10000);

-- ============================================================
-- PART 7: DROP PROCEDURES AFTER USE
-- ============================================================

DROP PROCEDURE IF EXISTS PopulateStates;
DROP PROCEDURE IF EXISTS PopulateDistricts;
DROP PROCEDURE IF EXISTS PopulateCensusZones;
DROP PROCEDURE IF EXISTS PopulateHouseholds;
DROP PROCEDURE IF EXISTS PopulateIndividuals;
DROP PROCEDURE IF EXISTS PopulateEducation;
DROP PROCEDURE IF EXISTS PopulateEmployment;
DROP PROCEDURE IF EXISTS PopulateHealth;
DROP PROCEDURE IF EXISTS PopulateEnumerators;

-- ============================================================
-- PART 8: FINAL VERIFICATION
-- ============================================================

SELECT 'States'             AS TableName, COUNT(*) AS TotalRecords FROM States
UNION ALL
SELECT 'Districts'          ,             COUNT(*)                 FROM Districts
UNION ALL
SELECT 'Census_Zones'       ,             COUNT(*)                 FROM Census_Zones
UNION ALL
SELECT 'Households'         ,             COUNT(*)                 FROM Households
UNION ALL
SELECT 'Individuals'        ,             COUNT(*)                 FROM Individuals
UNION ALL
SELECT 'Education_Records'  ,             COUNT(*)                 FROM Education_Records
UNION ALL
SELECT 'Employment_Records' ,             COUNT(*)                 FROM Employment_Records
UNION ALL
SELECT 'Health_Records'     ,             COUNT(*)                 FROM Health_Records
UNION ALL
SELECT 'Census_Enumerators' ,             COUNT(*)                 FROM Census_Enumerators;


