/******************************************************************************
 * PROJECT NAME: Integrated Supply Chain Logistics System
  * DATE: December 2024
 * DESCRIPTION: Master script containing DDL (Schema), DML (Data Seeding), 
 * and DQL (Analytical Queries & ML Datasets).
 ******************************************************************************/

-- ============================================================================
-- SECTION 1: DDL (DATA DEFINITION LANGUAGE)
-- Database Schema and Table Creation
-- ============================================================================

DROP DATABASE IF EXISTS supply_chain_db;
CREATE DATABASE supply_chain_db
    DEFAULT CHARACTER SET utf8mb4
    DEFAULT COLLATE utf8mb4_unicode_ci;

USE supply_chain_db;

-- ============================================================
-- TABLE: customers
-- ============================================================
CREATE TABLE customers (
    customer_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    customer_type VARCHAR(20) NOT NULL CHECK (customer_type IN ('Regular','VIP')),
    email VARCHAR(100) UNIQUE,
    phone_number VARCHAR(20),
    gender CHAR(1) CHECK (gender IN ('M','F')),
    registration_date DATETIME NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- TABLE: transporters
-- ============================================================
CREATE TABLE transporters (
    transporter_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    contact_email VARCHAR(100),
    phone_number VARCHAR(20)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- TABLE: vehicles
-- ============================================================
CREATE TABLE vehicles (
    vehicle_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    transporter_id BIGINT NOT NULL,
    plate_number VARCHAR(20) NOT NULL UNIQUE,
    capacity_kg DECIMAL(10,2) NOT NULL CHECK (capacity_kg > 0),
    status VARCHAR(20) NOT NULL CHECK (status IN ('active','inactive','maintenance')),
    FOREIGN KEY (transporter_id) REFERENCES transporters(transporter_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- TABLE: drivers
-- ============================================================
CREATE TABLE drivers (
    driver_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    license_number VARCHAR(50) NOT NULL UNIQUE,
    phone_number VARCHAR(20)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- TABLE: driver_assignments
-- ============================================================
CREATE TABLE driver_assignments (
    assignment_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    driver_id BIGINT NOT NULL,
    vehicle_id BIGINT NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE,
    FOREIGN KEY (driver_id) REFERENCES drivers(driver_id),
    FOREIGN KEY (vehicle_id) REFERENCES vehicles(vehicle_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- TABLE: logistic_centers
-- ============================================================
CREATE TABLE logistic_centers (
    logistic_center_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    city VARCHAR(80) NOT NULL,
    country VARCHAR(80) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- TABLE: routes
-- ============================================================
CREATE TABLE routes (
    route_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(120) NOT NULL UNIQUE,
    total_stops INT NOT NULL CHECK (total_stops > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- TABLE: route_stops
-- ============================================================
CREATE TABLE route_stops (
    route_stop_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    route_id BIGINT NOT NULL,
    logistic_center_id BIGINT NOT NULL,
    stop_order INT NOT NULL CHECK (stop_order > 0),
    estimated_time TIME,
    FOREIGN KEY (route_id) REFERENCES routes(route_id),
    FOREIGN KEY (logistic_center_id) REFERENCES logistic_centers(logistic_center_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- TABLE: shipments
-- ============================================================
CREATE TABLE shipments (
    shipment_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    sender_id BIGINT NOT NULL,
    receiver_id BIGINT NOT NULL,
    transporter_id BIGINT NOT NULL,
    route_id BIGINT NOT NULL,
    status VARCHAR(20) NOT NULL CHECK (status IN ('pending','in_transit','delivered','cancelled')),
    shipment_date DATE NOT NULL,
    delivery_date DATE,
    FOREIGN KEY (sender_id) REFERENCES customers(customer_id),
    FOREIGN KEY (receiver_id) REFERENCES customers(customer_id),
    FOREIGN KEY (transporter_id) REFERENCES transporters(transporter_id),
    FOREIGN KEY (route_id) REFERENCES routes(route_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- TABLE: packages
-- ============================================================
CREATE TABLE packages (
    package_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    shipment_id BIGINT NOT NULL,
    weight_kg DECIMAL(10,2) NOT NULL CHECK (weight_kg > 0),
    width_cm DECIMAL(10,2) NOT NULL,
    height_cm DECIMAL(10,2) NOT NULL,
    length_cm DECIMAL(10,2) NOT NULL,
    fragile BOOLEAN DEFAULT 0,
    FOREIGN KEY (shipment_id) REFERENCES shipments(shipment_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- TABLE: tracking_events
-- ============================================================
CREATE TABLE tracking_events (
    tracking_event_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    shipment_id BIGINT NOT NULL,
    event_type VARCHAR(30) NOT NULL CHECK (event_type IN ('picked_up','in_transit','arrived','delivered','exception')),
    event_time DATETIME NOT NULL,
    location VARCHAR(120),
    FOREIGN KEY (shipment_id) REFERENCES shipments(shipment_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- TABLE: shipment_documents
-- ============================================================
CREATE TABLE shipment_documents (
    shipment_id BIGINT PRIMARY KEY,
    xml_data TEXT NOT NULL,
    FOREIGN KEY (shipment_id) REFERENCES shipments(shipment_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ============================================================
-- TABLE: package_sensors
-- ============================================================
CREATE TABLE package_sensors (
    package_id BIGINT PRIMARY KEY,
    sensor_data JSON NOT NULL,
    FOREIGN KEY (package_id) REFERENCES packages(package_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/* FIRST VIEW vw_shipment_summary*/ 

USE supply_chain_db;

CREATE OR REPLACE VIEW vw_shipment_summary AS
SELECT 
    s.shipment_id,
    c1.first_name AS sender_first_name,
    c1.last_name AS sender_last_name,
    c2.first_name AS receiver_first_name,
    c2.last_name AS receiver_last_name,
    t.name AS transporter,
    r.name AS route_name,
    s.status,
    s.shipment_date,
    s.delivery_date
FROM shipments s
JOIN customers c1 ON s.sender_id = c1.customer_id
JOIN customers c2 ON s.receiver_id = c2.customer_id
JOIN transporters t ON s.transporter_id = t.transporter_id
JOIN routes r ON s.route_id = r.route_id;

/* SECOND VIEW vw_package_tracking*/

CREATE OR REPLACE VIEW vw_package_tracking AS
SELECT 
    p.package_id,
    p.shipment_id,
    te.event_type,
    te.event_time,
    te.location
FROM packages p
LEFT JOIN tracking_events te 
    ON p.shipment_id = te.shipment_id;


/* Stored Procedure #1: Create a New Shipment */
USE supply_chain_db;

DELIMITER $$

CREATE PROCEDURE sp_create_shipment(
    IN p_sender_id BIGINT,
    IN p_receiver_id BIGINT,
    IN p_transporter_id BIGINT,
    IN p_route_id BIGINT,
    IN p_shipment_date DATE,
    IN p_status VARCHAR(20),
    OUT p_new_shipment_id BIGINT
)
BEGIN
    INSERT INTO shipments (
        sender_id, receiver_id, transporter_id, route_id, 
        status, shipment_date
    )
    VALUES (
        p_sender_id, p_receiver_id, p_transporter_id, p_route_id,
        p_status, p_shipment_date
    );

    SET p_new_shipment_id = LAST_INSERT_ID();
END$$

DELIMITER ;


/* Stored Procedure #2: Add a Tracking Event */

DELIMITER $$

CREATE PROCEDURE sp_add_tracking_event(
    IN p_shipment_id BIGINT,
    IN p_event_type VARCHAR(30),
    IN p_event_time DATETIME,
    IN p_location VARCHAR(120)
)
BEGIN
    INSERT INTO tracking_events (
        shipment_id, event_type, event_time, location
    )
    VALUES (
        p_shipment_id, p_event_type, p_event_time, p_location
    );
END$$

DELIMITER ;

/* Stored Procedure #3: Update Shipment Status */

DELIMITER $$

CREATE PROCEDURE sp_update_shipment_status(
    IN p_shipment_id BIGINT,
    IN p_new_status VARCHAR(20)
)
BEGIN
    IF p_new_status NOT IN ('pending','in_transit','delivered','cancelled') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid status value.';
    END IF;

    UPDATE shipments
    SET status = p_new_status
    WHERE shipment_id = p_shipment_id;
END$$

DELIMITER ;

/* Stored Procedure #4: Assign a Driver to a Vehicle */

DELIMITER $$

CREATE PROCEDURE sp_assign_driver_to_vehicle(
    IN p_driver_id BIGINT,
    IN p_vehicle_id BIGINT,
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    -- Validate that driver exists
    IF NOT EXISTS (SELECT 1 FROM drivers WHERE driver_id = p_driver_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Driver does not exist.';
    END IF;

    -- Validate that vehicle exists
    IF NOT EXISTS (SELECT 1 FROM vehicles WHERE vehicle_id = p_vehicle_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Vehicle does not exist.';
    END IF;

    -- Prevent overlapping assignments for the same vehicle
    IF EXISTS (
        SELECT 1
        FROM driver_assignments
        WHERE vehicle_id = p_vehicle_id
        AND (
            (p_start_date BETWEEN start_date AND IFNULL(end_date, p_start_date))
            OR
            (p_end_date BETWEEN start_date AND IFNULL(end_date, p_end_date))
        )
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Vehicle is already assigned during this period.';
    END IF;

    -- Insert assignment
    INSERT INTO driver_assignments (
        driver_id, vehicle_id, start_date, end_date
    ) VALUES (
        p_driver_id, p_vehicle_id, p_start_date, p_end_date
    );

END$$

DELIMITER ;

/* Stored Procedure #5: Insert Package Sensor JSON */

DELIMITER $$

CREATE PROCEDURE sp_insert_package_sensor_data(
    IN p_package_id BIGINT,
    IN p_sensor_data JSON
)
BEGIN
    -- Validate that package exists
    IF NOT EXISTS (SELECT 1 FROM packages WHERE package_id = p_package_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Package does not exist.';
    END IF;

    -- Validate JSON format
    IF JSON_VALID(p_sensor_data) = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid JSON format.';
    END IF;

    INSERT INTO package_sensors (
        package_id, sensor_data
    ) VALUES (
        p_package_id, p_sensor_data
    );
END$$

DELIMITER ;


/* TRIGGERS */ 
USE supply_chain_db;

/* Trigger 1: Log every shipment status change */
DELIMITER $$

CREATE TRIGGER trg_log_status_change
AFTER UPDATE ON shipments
FOR EACH ROW
BEGIN
    -- Solo loguear si el estado cambió
    IF OLD.status <> NEW.status THEN
        INSERT INTO tracking_events (shipment_id, event_type, event_time, location)
        VALUES (NEW.shipment_id, 'status_change', NOW(), 'System Auto-Log');
    END IF;
END $$

DELIMITER ;

/* TRIGGER 2 - Prevent delivery_date < shipment_date*/

DELIMITER $$

CREATE TRIGGER trg_validate_delivery_date_before_insert
BEFORE INSERT ON supply_chain_db.shipments
FOR EACH ROW
BEGIN
    IF NEW.delivery_date IS NOT NULL 
       AND NEW.delivery_date < NEW.shipment_date THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Delivery date cannot be earlier than shipment date.';
    END IF;
END$$

DELIMITER ;



/* TRIGGER NUMBER 3 */ 

DELIMITER $$

CREATE TRIGGER trg_validate_delivery_date_before_update
BEFORE UPDATE ON supply_chain_db.shipments
FOR EACH ROW
BEGIN
    IF NEW.delivery_date <> OLD.delivery_date THEN
        IF NEW.delivery_date IS NOT NULL 
           AND NEW.delivery_date < NEW.shipment_date THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Delivery date cannot be earlier than shipment date.';
        END IF;
    END IF;
END$$

DELIMITER ;

/* INDEXES */
USE supply_chain_db;

/* SHIPMENTS */

CREATE INDEX idx_shipments_sender ON shipments(sender_id);
CREATE INDEX idx_shipments_receiver ON shipments(receiver_id);
CREATE INDEX idx_shipments_transporter ON shipments(transporter_id);
CREATE INDEX idx_shipments_route ON shipments(route_id);
CREATE INDEX idx_shipments_status ON shipments(status);

/* PACKAGES */

CREATE INDEX idx_packages_shipment ON packages(shipment_id);

/* TRACKING_EVENTS */

CREATE INDEX idx_tracking_shipments ON tracking_events(shipment_id);
CREATE INDEX idx_tracking_event_time ON tracking_events(event_time);

/* VEHICLES */ 
CREATE INDEX idx_vehicles_transporter ON vehicles(transporter_id);

/* ROUTE STOPS */

CREATE INDEX idx_route_stops_route ON route_stops(route_id);
CREATE INDEX idx_route_stops_logistic_center ON route_stops(logistic_center_id);

/* DRIVER ASSIGMENTS */

CREATE INDEX idx_driver_assign_driver ON driver_assignments(driver_id);
CREATE INDEX idx_driver_assign_vehicle ON driver_assignments(vehicle_id);


-- ============================================================================
-- SECTION 2: DML (DATA MANIPULATION LANGUAGE)
-- Data Seeding and Simulation Logic
-- ============================================================================

/* INSERT BLOCK — CUSTOMERS */

INSERT INTO supply_chain_db.customers 
(first_name, last_name, customer_type, email, phone_number, gender, registration_date)
VALUES
('Fernando', 'Rodriguez', 'Regular', 'fernando.rodriguez@example.com', '647-555-1020', 'M', '2023-01-15 10:23:00'),
('Camila', 'Paredes', 'VIP', 'camila.paredes@example.com', '416-555-8899', 'F', '2023-03-11 14:05:00'),
('Liam', 'Johnson', 'Regular', 'liam.johnson@example.com', '905-555-4411', 'M', '2022-11-02 09:16:00'),
('Olivia', 'Martinez', 'Regular', 'olivia.martinez@example.com', '778-555-3300', 'F', '2023-06-25 12:45:00'),
('Ethan', 'Garcia', 'VIP', 'ethan.garcia@example.com', '587-555-2201', 'M', '2023-04-19 08:33:00'),
('Sophia', 'Lopez', 'Regular', 'sophia.lopez@example.com', '236-555-7717', 'F', '2023-07-10 17:40:00'),
('Noah', 'Wilson', 'Regular', 'noah.wilson@example.com', '416-555-9931', 'M', '2022-12-07 11:22:00'),
('Emma', 'Torres', 'VIP', 'emma.torres@example.com', '647-555-4490', 'F', '2023-02-14 13:55:00'),
('Mateo', 'Hernandez', 'Regular', 'mateo.hernandez@example.com', '604-555-1288', 'M', '2023-08-09 09:47:00'),
('Ava', 'Santos', 'Regular', 'ava.santos@example.com', '902-555-5577', 'F', '2023-05-03 10:18:00'),
('Benjamin', 'Ramos', 'Regular', 'benjamin.ramos@example.com', '438-555-9044', 'M', '2022-10-28 15:00:00'),
('Isabella', 'Diaz', 'VIP', 'isabella.diaz@example.com', '514-555-6610', 'F', '2023-01-30 13:33:00'),
('Lucas', 'Nguyen', 'Regular', 'lucas.nguyen@example.com', '647-555-8766', 'M', '2023-04-21 16:11:00'),
('Mia', 'Fernandez', 'Regular', 'mia.fernandez@example.com', '431-555-3340', 'F', '2023-09-01 18:20:00'),
('James', 'Brown', 'VIP', 'james.brown@example.com', '905-555-2244', 'M', '2022-09-15 09:50:00'),
('Amelia', 'Vargas', 'Regular', 'amelia.vargas@example.com', '902-555-7765', 'F', '2023-03-28 11:30:00'),
('Oliver', 'Smith', 'Regular', 'oliver.smith@example.com', '905-555-5522', 'M', '2022-10-04 08:12:00'),
('Charlotte', 'Morales', 'VIP', 'charlotte.morales@example.com', '416-555-7887', 'F', '2023-07-12 12:25:00'),
('Henry', 'Reyes', 'Regular', 'henry.reyes@example.com', '647-555-5588', 'M', '2023-06-02 14:49:00'),
('Victoria', 'Castillo', 'Regular', 'victoria.castillo@example.com', '778-555-6770', 'F', '2023-01-19 15:34:00'),
('Daniel', 'Ramirez', 'Regular', 'daniel.ramirez@example.com', '514-555-2299', 'M', '2022-11-22 10:58:00'),
('Sofia', 'Munoz', 'VIP', 'sofia.munoz@example.com', '236-555-9023', 'F', '2023-08-17 11:40:00'),
('Michael', 'Lee', 'Regular', 'michael.lee@example.com', '604-555-7788', 'M', '2023-02-08 09:10:00'),
('Harper', 'Gutierrez', 'Regular', 'harper.gutierrez@example.com', '647-555-0044', 'F', '2023-04-15 16:29:00'),
('Alexander', 'Scott', 'VIP', 'alex.scott@example.com', '905-555-1200', 'M', '2023-07-29 12:01:00'),
('Ella', 'Jimenez', 'Regular', 'ella.jimenez@example.com', '506-555-8221', 'F', '2023-05-24 13:09:00'),
('Mason', 'Cruz', 'Regular', 'mason.cruz@example.com', '416-555-4457', 'M', '2023-06-11 08:50:00'),
('Luna', 'Flores', 'Regular', 'luna.flores@example.com', '647-555-9900', 'F', '2022-12-14 17:45:00'),
('Sebastian', 'Gomez', 'VIP', 'sebastian.gomez@example.com', '778-555-3212', 'M', '2023-03-04 09:55:00'),
('Aria', 'Cano', 'Regular', 'aria.cano@example.com', '587-555-6033', 'F', '2023-01-27 15:13:00');


/* TRANSPORTERS */ 

INSERT INTO supply_chain_db.transporters (name, contact_email, phone_number)
VALUES
('Maple Logistics Group', 'contact@maplelogistics.ca', '416-555-2100'),
('Northern Freight Solutions', 'info@northernfreight.ca', '647-555-9822'),
('Pacific Transport Group', 'support@pacifictransport.ca', '604-555-7711'),
('TrueNorth Delivery Services', 'service@truenorthdelivery.ca', '587-555-3390'),
('Ontario Express Cargo', 'help@ontarioexpress.ca', '905-555-4412'),
('WestCoast Freight Lines', 'contact@westcoastfreight.ca', '778-555-1200'),
('Prairie Transport Services', 'info@prairietransport.ca', '431-555-4477'),
('Atlantic Cargo Network', 'support@atlanticcargo.ca', '902-555-5531');


/*VEHICLES */

INSERT INTO supply_chain_db.vehicles (transporter_id, plate_number, capacity_kg, status)
VALUES
(1, 'ABX-1021', 12000, 'active'),
(1, 'ABX-2044', 15000, 'active'),
(2, 'NFS-5522', 18000, 'maintenance'),
(2, 'NFS-9931', 9500, 'active'),
(3, 'PTG-7780', 20000, 'inactive'),
(3, 'PTG-4412', 17500, 'active'),
(4, 'TND-3001', 8000, 'active'),
(4, 'TND-5012', 16000, 'maintenance'),
(5, 'OEC-1288', 9000, 'active'),
(5, 'OEC-7721', 7000, 'active'),
(6, 'WCF-4470', 14000, 'active'),
(6, 'WCF-8891', 21000, 'inactive'),
(7, 'PTS-6002', 13000, 'active'),
(7, 'PTS-9100', 15500, 'maintenance'),
(8, 'ACN-4403', 10000, 'active'),
(8, 'ACN-7742', 8500, 'inactive'),
(1, 'ABX-9981', 6000, 'active'),
(2, 'NFS-2208', 30000, 'active'),
(3, 'PTG-6611', 25000, 'active'),
(4, 'TND-8204', 5000, 'active');

/* DRIVERS*/

INSERT INTO supply_chain_db.drivers (name, license_number, phone_number)
VALUES
('Daniel Thompson', 'LIC-ON-1001', '416-555-1021'),
('Miguel Santos', 'LIC-ON-1002', '647-555-4411'),
('Carlos Hernandez', 'LIC-BC-2001', '604-555-7710'),
('Emily Johnson', 'LIC-BC-2002', '236-555-3890'),
('Juan Perez', 'LIC-AB-3001', '587-555-1299'),
('Andrew Wilson', 'LIC-AB-3002', '403-555-9981'),
('Luis Ramirez', 'LIC-QC-4001', '438-555-2044'),
('Samantha Lee', 'LIC-QC-4002', '514-555-6621'),
('Jorge Castillo', 'LIC-MB-5001', '431-555-9022'),
('Brian Foster', 'LIC-MB-5002', '204-555-3319'),
('Pedro Morales', 'LIC-NS-6001', '902-555-7821'),
('Sarah Mitchell', 'LIC-NS-6002', '782-555-4421'),
('Oscar Medina', 'LIC-SK-7001', '639-555-8844'),
('Hannah Rogers', 'LIC-SK-7002', '306-555-5511'),
('Ricardo Gomez', 'LIC-NL-8001', '709-555-1122'),
('Laura Bennett', 'LIC-NL-8002', '709-555-7741'),
('Victor Alvarez', 'LIC-ON-1003', '416-555-2299'),
('Carolina Diaz', 'LIC-ON-1004', '647-555-8800'),
('Jason Wright', 'LIC-BC-2003', '778-555-3301'),
('Natalia Vargas', 'LIC-BC-2004', '236-555-7400'),
('Brandon Cooper', 'LIC-AB-3003', '403-555-4410'),
('Diego Flores', 'LIC-AB-3004', '587-555-6678'),
('Kevin Morales', 'LIC-QC-4003', '438-555-0033'),
('Valentina Ruiz', 'LIC-QC-4004', '514-555-9090'),
('Ethan Brooks', 'LIC-MB-5003', '431-555-6670'),
('Maria Fernanda Paredes', 'LIC-MB-5004', '204-555-7711'),
('Gustavo Cabrera', 'LIC-NS-6003', '902-555-9455'),
('Jessica Carter', 'LIC-NS-6004', '782-555-2291'),
('Julian Ortiz', 'LIC-SK-7003', '639-555-4450'),
('Marcus Grant', 'LIC-SK-7004', '306-555-9081'),
('Sebastian Lopez', 'LIC-NL-8003', '709-555-6679'),
('Ana Paula Rivera', 'LIC-NL-8004', '709-555-8891'),
('Christian Baker', 'LIC-ON-1005', '416-555-4410'),
('David Salazar', 'LIC-ON-1006', '647-555-2290'),
('Elena Torres', 'LIC-ON-1007', '416-555-7755');

/* DRIVER_ASSIGNMENTS */ 

INSERT INTO supply_chain_db.driver_assignments 
(driver_id, vehicle_id, start_date, end_date)
VALUES
(1, 3, '2022-01-10', '2022-04-18'),
(2, 5, '2022-02-14', '2022-06-30'),
(3, 7, '2022-03-01', '2022-08-10'),
(4, 2, '2022-04-05', '2022-07-25'),
(5, 1, '2022-05-12', '2022-10-01'),
(6, 4, '2022-06-20', '2022-12-12'),
(7, 6, '2022-07-15', '2022-11-30'),
(8, 8, '2022-08-03', '2023-01-27'),
(9, 9, '2022-09-09', '2023-03-15'),
(10, 10, '2022-10-11', '2023-02-28'),
(11, 11, '2022-11-20', '2023-04-30'),
(12, 12, '2022-12-01', '2023-05-22'),
(13, 13, '2023-01-04', '2023-06-29'),
(14, 14, '2023-02-16', '2023-09-05'),
(15, 15, '2023-03-12', '2023-10-20'),
(16, 16, '2023-04-08', '2023-12-14'),
(17, 17, '2023-05-01', '2023-11-10'),
(18, 18, '2023-06-09', '2023-12-28'),
(19, 19, '2023-07-20', '2024-01-15'),
(20, 20, '2023-08-04', '2024-01-30'),
(21, 1, '2023-09-10', NULL),
(22, 2, '2023-10-01', NULL),
(23, 3, '2023-10-15', NULL),
(24, 4, '2023-11-02', NULL),
(25, 5, '2023-11-18', NULL),
(26, 6, '2023-12-01', NULL),
(27, 7, '2024-01-05', NULL),
(28, 8, '2024-01-12', NULL),
(29, 9, '2024-01-20', NULL),
(30, 10, '2024-01-28', NULL),
(31, 11, '2024-02-03', NULL),
(32, 12, '2024-02-10', NULL),
(33, 13, '2024-02-18', NULL),
(34, 14, '2024-02-25', NULL),
(35, 15, '2024-03-01', NULL),
(1, 16, '2024-03-08', NULL),
(3, 17, '2024-03-12', NULL),
(5, 18, '2024-03-15', NULL),
(7, 19, '2024-03-20', NULL),
(9, 20, '2024-03-28', NULL),
(11, 1, '2024-04-02', NULL),
(13, 2, '2024-04-10', NULL),
(15, 3, '2024-04-15', NULL),
(17, 4, '2024-04-20', NULL),
(19, 5, '2024-04-28', NULL),
(21, 6, '2024-05-01', NULL),
(23, 7, '2024-05-05', NULL),
(25, 8, '2024-05-10', NULL);

/* LOGISTIC_CENTERS (12 registros)*/ 

INSERT INTO supply_chain_db.logistic_centers (name, city, country)
VALUES
('Toronto Distribution Hub', 'Toronto', 'Canada'),
('Montreal Air Cargo Center', 'Montreal', 'Canada'),
('Vancouver Port Storage', 'Vancouver', 'Canada'),
('Calgary Logistics Terminal', 'Calgary', 'Canada'),
('Ottawa Freight Station', 'Ottawa', 'Canada'),
('Edmonton Cargo Facility', 'Edmonton', 'Canada'),
('Winnipeg Central Warehouse', 'Winnipeg', 'Canada'),
('Halifax Atlantic Hub', 'Halifax', 'Canada'),
('Quebec City Logistics Park', 'Quebec City', 'Canada'),
('Hamilton Industrial Center', 'Hamilton', 'Canada'),
('Mississauga Transport Depot', 'Mississauga', 'Canada'),
('Saskatoon Prairie Cargo', 'Saskatoon', 'Canada');


/*ROUTES */
INSERT INTO supply_chain_db.routes (name, total_stops)
VALUES
('Toronto to Ottawa Route', 4),
('Ottawa to Montreal Route', 3),
('Montreal to Quebec City Route', 4),
('Vancouver to Calgary Route', 5),
('Calgary to Edmonton Route', 3),
('Edmonton to Winnipeg Route', 6),
('Winnipeg to Saskatoon Route', 4),
('Saskatoon to Calgary Route', 5),
('Toronto to Hamilton Route', 3),
('Hamilton to Mississauga Route', 4),
('Mississauga to Toronto Route', 3),
('Halifax to Montreal Route', 6);

/* ROUTE_STOPS (60 registros)*/

INSERT INTO supply_chain_db.route_stops (route_id, logistic_center_id, stop_order, estimated_time)
VALUES
-- Route 1: Toronto to Ottawa (4 stops)
(1, 1, 1, '02:00:00'),
(1, 12, 2, '03:00:00'),
(1, 10, 3, '04:00:00'),
(1, 5, 4, '05:00:00'),

-- Route 2: Ottawa to Montreal (3 stops)
(2, 5, 1, '01:00:00'),
(2, 2, 2, '02:30:00'),
(2, 9, 3, '04:00:00'),

-- Route 3: Montreal to Quebec City (4 stops)
(3, 2, 1, '01:00:00'),
(3, 9, 2, '02:00:00'),
(3, 8, 3, '04:00:00'),
(3, 1, 4, '06:00:00'),

-- Route 4: Vancouver to Calgary (5 stops)
(4, 3, 1, '02:00:00'),
(4, 4, 2, '04:30:00'),
(4, 6, 3, '07:00:00'),
(4, 12, 4, '09:00:00'),
(4, 7, 5, '12:00:00'),

-- Route 5: Calgary to Edmonton (3 stops)
(5, 4, 1, '01:00:00'),
(5, 6, 2, '03:00:00'),
(5, 7, 3, '06:00:00'),

-- Route 6: Edmonton to Winnipeg (6 stops)
(6, 6, 1, '01:30:00'),
(6, 12, 2, '03:00:00'),
(6, 7, 3, '06:00:00'),
(6, 4, 4, '08:00:00'),
(6, 10, 5, '12:00:00'),
(6, 1, 6, '15:00:00'),

-- Route 7: Winnipeg to Saskatoon (4 stops)
(7, 7, 1, '01:00:00'),
(7, 12, 2, '03:00:00'),
(7, 4, 3, '06:00:00'),
(7, 6, 4, '09:00:00'),

-- Route 8: Saskatoon to Calgary (5 stops)
(8, 12, 1, '01:30:00'),
(8, 4, 2, '03:30:00'),
(8, 6, 3, '06:00:00'),
(8, 7, 4, '09:00:00'),
(8, 10, 5, '12:00:00'),

-- Route 9: Toronto to Hamilton (3 stops)
(9, 1, 1, '00:45:00'),
(9, 12, 2, '01:30:00'),
(9, 10, 3, '02:30:00'),

-- Route 10: Hamilton to Mississauga (4 stops)
(10, 10, 1, '00:40:00'),
(10, 12, 2, '01:30:00'),
(10, 1, 3, '02:20:00'),
(10, 5, 4, '04:00:00'),

-- Route 11: Mississauga to Toronto (3 stops)
(11, 12, 1, '00:20:00'),
(11, 1, 2, '00:45:00'),
(11, 10, 3, '01:30:00'),

-- Route 12: Halifax to Montreal (6 stops)
(12, 8, 1, '02:00:00'),
(12, 9, 2, '04:00:00'),
(12, 2, 3, '06:00:00'),
(12, 5, 4, '08:00:00'),
(12, 1, 5, '10:00:00'),
(12, 10, 6, '12:00:00');

/* SHIPMENTS */

INSERT INTO supply_chain_db.shipments
(sender_id, receiver_id, transporter_id, route_id, status, shipment_date, delivery_date)
VALUES
-- PENDING (first 5)
(3, 12, 1, 4, 'pending', '2023-02-05', NULL),
(7, 1, 2, 1, 'pending', '2023-03-12', NULL),
(10, 18, 3, 6, 'pending', '2023-04-20', NULL),
(15, 5, 4, 9, 'pending', '2023-05-17', NULL),
(21, 9, 5, 7, 'pending', '2023-07-01', NULL),

-- IN TRANSIT (7 records)
(8, 3, 6, 2, 'in_transit', '2023-01-15', NULL),
(14, 28, 7, 8, 'in_transit', '2023-03-02', NULL),
(20, 11, 1, 3, 'in_transit', '2023-04-11', NULL),
(2, 30, 4, 5, 'in_transit', '2023-05-25', NULL),
(6, 16, 8, 10, 'in_transit', '2023-06-19', NULL),
(19, 24, 3, 12, 'in_transit', '2023-07-28', NULL),
(12, 7, 5, 4, 'in_transit', '2023-08-03', NULL),

-- DELIVERED (13 records)
(4, 17, 2, 4, 'delivered', '2023-03-10', '2023-03-13'),
(11, 6, 3, 1, 'delivered', '2023-01-22', '2023-01-26'),
(22, 10, 5, 7, 'delivered', '2023-02-09', '2023-02-14'),
(9, 15, 7, 8, 'delivered', '2023-04-03', '2023-04-08'),
(18, 23, 8, 6, 'delivered', '2023-05-17', '2023-05-20'),
(13, 2, 4, 12, 'delivered', '2023-06-11', '2023-06-16'),
(1, 8, 6, 9, 'delivered', '2023-07-05', '2023-07-08'),
(26, 4, 7, 11, 'delivered', '2023-08-14', '2023-08-17'),
(29, 13, 1, 3, 'delivered', '2023-09-01', '2023-09-05'),
(16, 25, 2, 5, 'delivered', '2023-10-07', '2023-10-12'),
(5, 14, 3, 6, 'delivered', '2023-11-02', '2023-11-06'),
(23, 19, 8, 4, 'delivered', '2023-12-01', '2023-12-04'),
(30, 27, 6, 10, 'delivered', '2024-01-15', '2024-01-19'),

-- PENDING (3 registros adicionales)
(17, 9, 2, 6, 'pending', '2023-09-05', NULL),
(25, 14, 7, 3, 'pending', '2023-10-11', NULL),
(6, 20, 4, 8, 'pending', '2023-11-18', NULL),

-- IN TRANSIT (5 registros)
(3, 26, 1, 9, 'in_transit', '2023-07-12', NULL),
(8, 21, 6, 2, 'in_transit', '2023-08-25', NULL),
(19, 4, 3, 7, 'in_transit', '2023-09-30', NULL),
(11, 30, 8, 10, 'in_transit', '2023-10-15', NULL),
(14, 2, 5, 11, 'in_transit', '2023-12-19', NULL),

-- DELIVERED (12 registros)
(2, 17, 7, 4, 'delivered', '2023-01-18', '2023-01-22'),
(7, 28, 3, 6, 'delivered', '2023-02-10', '2023-02-13'),
(13, 9, 5, 1, 'delivered', '2023-03-05', '2023-03-10'),
(21, 15, 8, 8, 'delivered', '2023-04-18', '2023-04-22'),
(6, 12, 2, 7, 'delivered', '2023-05-09', '2023-05-14'),
(16, 3, 4, 5, 'delivered', '2023-06-04', '2023-06-07'),
(29, 8, 1, 2, 'delivered', '2023-07-23', '2023-07-27'),
(30, 26, 6, 10, 'delivered', '2023-08-31', '2023-09-04'),
(9, 22, 4, 12, 'delivered', '2023-10-02', '2023-10-06'),
(18, 10, 3, 6, 'delivered', '2023-11-17', '2023-11-22'),
(24, 1, 7, 8, 'delivered', '2023-12-03', '2023-12-08'),
(12, 27, 5, 9, 'delivered', '2024-01-12', '2024-01-16'),

-- CANCELLED (5 registros)
(4, 23, 6, 11, 'cancelled', '2023-02-10', NULL),
(15, 7, 2, 4, 'cancelled', '2023-06-15', NULL),
(26, 19, 3, 3, 'cancelled', '2023-08-27', NULL),
(1, 13, 8, 6, 'cancelled', '2023-10-21', NULL),
(20, 5, 4, 1, 'cancelled', '2023-12-29', NULL),

-- IN TRANSIT (5 registros)
(9, 14, 3, 5, 'in_transit', '2024-02-05', NULL),
(18, 27, 6, 9, 'in_transit', '2024-03-01', NULL),
(12, 4, 1, 3, 'in_transit', '2024-03-18', NULL),
(6, 29, 5, 10, 'in_transit', '2024-04-02', NULL),
(22, 8, 7, 6, 'in_transit', '2024-04-27', NULL),

-- DELIVERED (26 registros)
(3, 11, 4, 12, 'delivered', '2023-01-09', '2023-01-14'),
(7, 25, 2, 7, 'delivered', '2023-02-14', '2023-02-18'),
(10, 30, 8, 2, 'delivered', '2023-03-21', '2023-03-25'),
(14, 6, 5, 4, 'delivered', '2023-04-11', '2023-04-15'),
(19, 12, 3, 8, 'delivered', '2023-05-08', '2023-05-12'),
(21, 17, 4, 1, 'delivered', '2023-05-29', '2023-06-03'),
(28, 5, 6, 6, 'delivered', '2023-06-19', '2023-06-23'),
(16, 23, 7, 3, 'delivered', '2023-07-10', '2023-07-14'),
(24, 19, 1, 9, 'delivered', '2023-08-01', '2023-08-05'),
(5, 27, 8, 11, 'delivered', '2023-08-22', '2023-08-26'),
(30, 14, 3, 5, 'delivered', '2023-09-15', '2023-09-20'),
(11, 18, 2, 7, 'delivered', '2023-10-02', '2023-10-06'),
(20, 9, 5, 12, 'delivered', '2023-10-27', '2023-10-31'),
(26, 13, 4, 2, 'delivered', '2023-11-11', '2023-11-15'),
(8, 22, 7, 4, 'delivered', '2023-11-29', '2023-12-03'),
(15, 1, 6, 10, 'delivered', '2023-12-14', '2023-12-18'),
(27, 3, 2, 8, 'delivered', '2023-12-27', '2023-12-31'),
(13, 26, 1, 6, 'delivered', '2024-01-09', '2024-01-14'),
(2, 17, 7, 11, 'delivered', '2024-01-25', '2024-01-29'),
(29, 8, 4, 3, 'delivered', '2024-02-13', '2024-02-17'),
(1, 10, 5, 1, 'delivered', '2024-03-05', '2024-03-10'),
(12, 28, 3, 7, 'delivered', '2024-03-26', '2024-03-30'),
(18, 30, 6, 5, 'delivered', '2024-04-11', '2024-04-15'),
(23, 21, 1, 9, 'delivered', '2024-04-25', '2024-04-29'),
(17, 6, 8, 12, 'delivered', '2024-05-09', '2024-05-13'),
(4, 20, 7, 4, 'delivered', '2024-05-28', '2024-06-01'),

-- CANCELLED (4 registros)
(6, 18, 5, 10, 'cancelled', '2023-01-17', NULL),
(9, 29, 2, 3, 'cancelled', '2023-04-22', NULL),
(13, 7, 8, 6, 'cancelled', '2023-09-14', NULL),
(22, 11, 4, 2, 'cancelled', '2023-12-20', NULL);

/*INSERT SHIPMENTS PACKAGES*/ 

INSERT INTO supply_chain_db.packages
(shipment_id, weight_kg, width_cm, height_cm, length_cm, fragile)
VALUES
-- Shipments 1–10
(1, 3.5, 20, 15, 30, 0),
(1, 1.2, 12, 10, 18, 1),
(2, 4.8, 25, 20, 35, 0),
(3, 2.3, 18, 12, 22, 0),
(3, 6.1, 30, 22, 40, 1),
(3, 1.1, 10, 10, 12, 0),
(4, 3.9, 22, 18, 28, 0),
(5, 8.2, 35, 30, 45, 1),
(6, 5.0, 28, 22, 38, 0),
(7, 2.7, 18, 15, 25, 0),
(7, 1.9, 15, 12, 20, 1),
(8, 4.4, 25, 18, 32, 0),
(9, 3.1, 20, 16, 28, 0),
(10, 1.5, 14, 10, 18, 1),

-- Shipments 11–20
(11, 2.9, 19, 15, 27, 0),
(11, 4.2, 26, 20, 35, 0),
(12, 6.5, 32, 25, 40, 1),
(13, 1.8, 15, 12, 20, 0),
(14, 7.2, 34, 30, 45, 1),
(15, 2.3, 18, 14, 25, 0),
(16, 5.8, 30, 24, 38, 0),
(17, 3.7, 22, 18, 30, 0),
(18, 2.1, 15, 12, 20, 0),
(18, 1.4, 12, 10, 18, 1),
(19, 4.6, 28, 20, 36, 0),
(20, 6.0, 30, 22, 40, 1),

-- Shipments 21–30
(21, 3.3, 20, 16, 28, 0),
(21, 2.0, 15, 12, 22, 1),
(22, 5.1, 28, 22, 35, 0),
(22, 1.9, 14, 12, 20, 1),
(23, 4.0, 25, 20, 32, 0),
(24, 3.6, 22, 16, 28, 0),
(25, 2.4, 18, 12, 25, 0),
(25, 1.3, 12, 10, 18, 1),
(26, 6.4, 32, 25, 42, 0),
(27, 3.2, 20, 15, 28, 1),
(28, 7.9, 35, 28, 45, 1),
(29, 1.7, 14, 12, 20, 0),
(29, 2.6, 18, 14, 25, 0),
(30, 4.8, 26, 22, 35, 1),

-- Shipments 31–40
(31, 3.2, 20, 16, 28, 0),
(32, 6.1, 30, 24, 40, 1),
(33, 2.5, 18, 14, 25, 0),
(33, 1.0, 10, 10, 15, 1),
(34, 5.7, 28, 22, 36, 0),
(35, 2.2, 16, 12, 22, 0),
(36, 4.5, 26, 20, 34, 0),
(37, 3.4, 22, 16, 30, 0),
(38, 2.9, 18, 14, 24, 0),
(39, 1.6, 12, 10, 18, 1),
(40, 7.0, 34, 26, 44, 1),

-- Shipments 41–45
(41, 3.8, 22, 18, 30, 0),
(41, 1.9, 15, 12, 22, 1),
(42, 5.4, 28, 22, 36, 0),
(43, 2.7, 18, 14, 24, 0),
(44, 6.2, 30, 24, 40, 1),
(45, 3.1, 20, 16, 28, 0),

-- Shipments 46–50
(46, 4.4, 25, 20, 34, 0),
(46, 1.8, 14, 12, 20, 1),
(47, 7.1, 34, 28, 45, 1),
(48, 2.3, 16, 12, 24, 0),
(48, 1.2, 12, 10, 18, 0),
(49, 5.9, 30, 22, 38, 1),
(50, 3.0, 20, 15, 28, 0),

-- Shipments 51–55
(51, 4.7, 26, 20, 35, 0),
(52, 2.8, 18, 14, 25, 0),
(53, 6.3, 32, 26, 42, 1),
(54, 3.4, 22, 18, 30, 0),
(54, 1.7, 14, 12, 20, 1),
(55, 2.0, 16, 12, 22, 0),

-- Shipments 56–60
(56, 5.5, 28, 22, 36, 1),
(56, 2.4, 18, 14, 24, 0),
(57, 3.9, 22, 18, 30, 0),
(58, 7.4, 35, 28, 46, 1),
(59, 1.6, 12, 10, 18, 0),
(59, 2.3, 16, 12, 22, 1),
(60, 4.2, 24, 18, 32, 0),

-- Shipments 61–65
(61, 3.6, 20, 16, 28, 0),
(62, 6.8, 32, 25, 42, 1),
(63, 2.7, 18, 14, 25, 0),
(64, 1.3, 12, 10, 18, 1),
(64, 2.1, 14, 12, 22, 0),
(65, 5.8, 30, 24, 40, 1),

-- Shipments 66–70
(66, 4.6, 26, 20, 34, 0),
(66, 1.9, 14, 10, 20, 1),
(67, 3.0, 20, 15, 28, 0),
(68, 7.2, 34, 26, 44, 1),
(69, 2.8, 18, 14, 24, 0),
(70, 6.0, 30, 23, 40, 1),

-- Shipments 71–75
(71, 3.3, 20, 16, 28, 0),
(72, 5.7, 28, 22, 36, 1),
(73, 1.5, 12, 10, 18, 0),
(73, 2.9, 18, 14, 24, 1),
(74, 4.1, 24, 18, 32, 0),
(75, 6.9, 34, 27, 44, 1),

-- Shipments 76–80
(76, 3.7, 22, 16, 30, 0),
(77, 5.0, 28, 22, 36, 1),
(78, 2.2, 16, 12, 22, 0),
(79, 1.8, 14, 12, 18, 1),
(79, 3.6, 20, 14, 28, 0),
(80, 7.7, 36, 29, 47, 1),

-- Shipments 81–85
(81, 3.0, 20, 16, 28, 0),
(82, 6.4, 32, 25, 42, 1),
(83, 2.6, 18, 14, 25, 0),
(84, 1.4, 12, 10, 18, 1),
(84, 2.3, 15, 12, 22, 0),
(85, 5.6, 30, 24, 40, 1),

-- Extra packages for shipments with lower volume

(12, 3.2, 20, 15, 28, 0),
(15, 2.1, 16, 12, 24, 1),
(18, 4.3, 24, 18, 32, 0),
(20, 5.9, 30, 22, 38, 1),
(23, 3.6, 22, 16, 29, 0),
(26, 2.7, 18, 14, 25, 1),
(27, 4.8, 26, 20, 34, 0),
(30, 1.9, 14, 12, 20, 1),
(32, 3.4, 20, 16, 28, 0),
(34, 2.2, 15, 12, 22, 0),
(36, 5.1, 28, 22, 36, 1),
(38, 3.3, 20, 15, 27, 0),
(40, 6.7, 32, 24, 42, 1),
(42, 1.8, 14, 10, 18, 0),
(45, 2.4, 18, 14, 25, 1),
(47, 3.8, 22, 18, 30, 0),
(50, 4.9, 26, 20, 34, 1),
(53, 6.2, 30, 23, 41, 0),
(57, 1.7, 14, 12, 21, 1),
(61, 4.0, 25, 20, 33, 0),
(67, 2.9, 18, 14, 25, 0),
(72, 5.5, 28, 22, 36, 1),
(85, 1.6, 12, 10, 18, 0);

/*    */ 
INSERT INTO supply_chain_db.tracking_events
(shipment_id, event_type, event_time, location)
VALUES
-- Shipment 1 (delivered)
(1, 'picked_up', '2023-01-04 09:12:00', 'Toronto'),
(1, 'in_transit', '2023-01-05 13:40:00', 'Ottawa'),
(1, 'arrived', '2023-01-06 10:05:00', 'Montreal'),
(1, 'delivered', '2023-01-06 15:22:00', 'Montreal'),

-- Shipment 2 (in_transit)
(2, 'picked_up', '2023-02-10 08:50:00', 'Calgary'),
(2, 'in_transit', '2023-02-11 14:10:00', 'Regina'),
(2, 'arrived', '2023-02-12 11:30:00', 'Winnipeg'),

-- Shipment 3 (delivered)
(3, 'picked_up', '2023-03-02 09:20:00', 'Vancouver'),
(3, 'in_transit', '2023-03-03 15:00:00', 'Kamloops'),
(3, 'arrived', '2023-03-04 12:40:00', 'Calgary'),
(3, 'delivered', '2023-03-05 16:55:00', 'Calgary'),

-- Shipment 4 (delivered)
(4, 'picked_up', '2023-03-15 10:00:00', 'Toronto'),
(4, 'in_transit', '2023-03-16 14:20:00', 'Kingston'),
(4, 'arrived', '2023-03-17 09:40:00', 'Ottawa'),
(4, 'delivered', '2023-03-17 17:10:00', 'Ottawa'),

-- Shipment 5 (delivered)
(5, 'picked_up', '2023-04-05 08:30:00', 'Halifax'),
(5, 'in_transit', '2023-04-06 11:50:00', 'Moncton'),
(5, 'arrived', '2023-04-07 13:20:00', 'Quebec City'),
(5, 'delivered', '2023-04-08 16:45:00', 'Montreal'),

-- Shipment 6 (in_transit)
(6, 'picked_up', '2023-05-02 09:10:00', 'Edmonton'),
(6, 'in_transit', '2023-05-03 14:00:00', 'Calgary'),
(6, 'arrived', '2023-05-04 12:10:00', 'Regina'),

-- Shipment 7 (delivered)
(7, 'picked_up', '2023-05-11 07:55:00', 'Toronto'),
(7, 'in_transit', '2023-05-12 13:22:00', 'Ottawa'),
(7, 'arrived', '2023-05-13 11:30:00', 'Montreal'),
(7, 'delivered', '2023-05-13 17:05:00', 'Montreal'),

-- Shipment 8 (delivered)
(8, 'picked_up', '2023-06-01 09:00:00', 'Vancouver'),
(8, 'in_transit', '2023-06-02 14:30:00', 'Kelowna'),
(8, 'arrived', '2023-06-03 11:50:00', 'Calgary'),
(8, 'delivered', '2023-06-04 16:40:00', 'Edmonton'),

-- Shipment 9 (delivered)
(9, 'picked_up', '2023-06-15 10:10:00', 'Toronto'),
(9, 'in_transit', '2023-06-16 15:00:00', 'Ottawa'),
(9, 'arrived', '2023-06-17 12:30:00', 'Montreal'),
(9, 'delivered', '2023-06-17 18:05:00', 'Montreal'),

-- Shipment 10 (pending — only 1 event)
(10, 'picked_up', '2023-06-20 09:30:00', 'Calgary'),

-- Shipment 11 (delivered)
(11, 'picked_up', '2023-07-05 09:40:00', 'Halifax'),
(11, 'in_transit', '2023-07-06 13:50:00', 'Quebec City'),
(11, 'arrived', '2023-07-07 12:15:00', 'Montreal'),
(11, 'delivered', '2023-07-08 17:00:00', 'Montreal'),

-- Shipment 12 (in_transit)
(12, 'picked_up', '2023-07-15 08:55:00', 'Toronto'),
(12, 'in_transit', '2023-07-16 14:00:00', 'Kingston'),
(12, 'arrived', '2023-07-17 11:45:00', 'Ottawa'),

-- Shipment 13 (delivered)
(13, 'picked_up', '2023-08-02 09:05:00', 'Edmonton'),
(13, 'in_transit', '2023-08-03 14:25:00', 'Calgary'),
(13, 'arrived', '2023-08-04 13:00:00', 'Regina'),
(13, 'delivered', '2023-08-05 17:10:00', 'Winnipeg'),

-- Shipment 14 (delivered)
(14, 'picked_up', '2023-08-20 09:20:00', 'Toronto'),
(14, 'in_transit', '2023-08-21 14:10:00', 'Ottawa'),
(14, 'arrived', '2023-08-22 12:00:00', 'Montreal'),
(14, 'delivered', '2023-08-22 17:25:00', 'Montreal'),

-- Shipment 15 (delivered)
(15, 'picked_up', '2023-09-01 08:40:00', 'Vancouver'),
(15, 'in_transit', '2023-09-02 14:10:00', 'Kamloops'),
(15, 'arrived', '2023-09-03 12:35:00', 'Calgary'),
(15, 'delivered', '2023-09-04 16:55:00', 'Edmonton'),

-- Shipment 16 (in_transit)
(16, 'picked_up', '2023-09-10 09:50:00', 'Toronto'),
(16, 'in_transit', '2023-09-11 13:20:00', 'Ottawa'),
(16, 'arrived', '2023-09-12 11:30:00', 'Montreal'),

-- Shipment 17 (in_transit)
(17, 'picked_up', '2023-09-20 08:30:00', 'Calgary'),
(17, 'in_transit', '2023-09-21 13:40:00', 'Regina'),
(17, 'arrived', '2023-09-22 11:10:00', 'Winnipeg'),

-- Shipment 18 (delivered)
(18, 'picked_up', '2023-10-02 09:15:00', 'Toronto'),
(18, 'in_transit', '2023-10-03 14:05:00', 'Ottawa'),
(18, 'arrived', '2023-10-04 12:20:00', 'Montreal'),
(18, 'delivered', '2023-10-04 17:40:00', 'Montreal'),

-- Shipment 19 (exception case)
(19, 'picked_up', '2023-10-10 09:10:00', 'Vancouver'),
(19, 'in_transit', '2023-10-11 13:50:00', 'Kamloops'),
(19, 'exception', '2023-10-12 11:45:00', 'Calgary'),

-- Shipment 20 (pending)
(20, 'picked_up', '2023-10-15 08:55:00', 'Toronto'),

-- Shipment 21 (delivered)
(21, 'picked_up', '2023-10-20 09:10:00', 'Toronto'),
(21, 'in_transit', '2023-10-21 14:40:00', 'Kingston'),
(21, 'arrived', '2023-10-22 12:10:00', 'Ottawa'),
(21, 'delivered', '2023-10-22 17:30:00', 'Ottawa'),

-- Shipment 22 (delivered)
(22, 'picked_up', '2023-10-25 08:55:00', 'Vancouver'),
(22, 'in_transit', '2023-10-26 13:20:00', 'Kamloops'),
(22, 'arrived', '2023-10-27 11:40:00', 'Calgary'),
(22, 'delivered', '2023-10-28 16:35:00', 'Edmonton'),

-- Shipment 23 (delivered)
(23, 'picked_up', '2023-11-01 09:12:00', 'Toronto'),
(23, 'in_transit', '2023-11-02 14:55:00', 'Ottawa'),
(23, 'arrived', '2023-11-03 12:10:00', 'Montreal'),
(23, 'delivered', '2023-11-03 17:00:00', 'Montreal'),

-- Shipment 24 (delivered)
(24, 'picked_up', '2023-11-05 08:45:00', 'Calgary'),
(24, 'in_transit', '2023-11-06 13:10:00', 'Regina'),
(24, 'arrived', '2023-11-07 12:20:00', 'Winnipeg'),
(24, 'delivered', '2023-11-08 16:30:00', 'Winnipeg'),

-- Shipment 25 (in_transit)
(25, 'picked_up', '2023-11-10 09:25:00', 'Edmonton'),
(25, 'in_transit', '2023-11-11 14:30:00', 'Calgary'),
(25, 'arrived', '2023-11-12 12:15:00', 'Regina'),

-- Shipment 26 (delivered)
(26, 'picked_up', '2023-11-15 09:10:00', 'Toronto'),
(26, 'in_transit', '2023-11-16 14:20:00', 'Kingston'),
(26, 'arrived', '2023-11-17 11:50:00', 'Ottawa'),
(26, 'delivered', '2023-11-17 16:50:00', 'Ottawa'),

-- Shipment 27 (delivered)
(27, 'picked_up', '2023-11-20 08:32:00', 'Vancouver'),
(27, 'in_transit', '2023-11-21 14:00:00', 'Kelowna'),
(27, 'arrived', '2023-11-22 12:40:00', 'Calgary'),
(27, 'delivered', '2023-11-23 17:25:00', 'Edmonton'),

-- Shipment 28 (exception)
(28, 'picked_up', '2023-12-01 09:00:00', 'Toronto'),
(28, 'in_transit', '2023-12-02 13:40:00', 'Ottawa'),
(28, 'exception', '2023-12-03 12:15:00', 'Montreal'),

-- Shipment 29 (delivered)
(29, 'picked_up', '2023-12-10 08:50:00', 'Calgary'),
(29, 'in_transit', '2023-12-11 13:25:00', 'Regina'),
(29, 'arrived', '2023-12-12 11:30:00', 'Winnipeg'),
(29, 'delivered', '2023-12-12 17:00:00', 'Winnipeg'),

-- Shipment 30 (in_transit)
(30, 'picked_up', '2024-01-05 09:20:00', 'Toronto'),
(30, 'in_transit', '2024-01-06 14:00:00', 'Kingston'),
(30, 'arrived', '2024-01-07 11:55:00', 'Ottawa'),

-- Shipment 31 (delivered)
(31, 'picked_up', '2024-01-10 08:30:00', 'Vancouver'),
(31, 'in_transit', '2024-01-11 14:40:00', 'Kamloops'),
(31, 'arrived', '2024-01-12 12:05:00', 'Calgary'),
(31, 'delivered', '2024-01-13 16:50:00', 'Edmonton'),

-- Shipment 32 (delivered)
(32, 'picked_up', '2024-01-15 09:05:00', 'Toronto'),
(32, 'in_transit', '2024-01-16 13:55:00', 'Ottawa'),
(32, 'arrived', '2024-01-17 12:10:00', 'Montreal'),
(32, 'delivered', '2024-01-17 17:05:00', 'Montreal'),

-- Shipment 33 (delivered)
(33, 'picked_up', '2024-01-20 09:15:00', 'Calgary'),
(33, 'in_transit', '2024-01-21 14:00:00', 'Regina'),
(33, 'arrived', '2024-01-22 11:25:00', 'Winnipeg'),
(33, 'delivered', '2024-01-22 16:40:00', 'Winnipeg'),

-- Shipment 34 (in_transit)
(34, 'picked_up', '2024-01-25 09:40:00', 'Toronto'),
(34, 'in_transit', '2024-01-26 14:10:00', 'Ottawa'),
(34, 'arrived', '2024-01-27 12:30:00', 'Montreal'),

-- Shipment 35 (pending)
(35, 'picked_up', '2024-02-01 08:55:00', 'Vancouver'),

-- Shipment 36 (delivered)
(36, 'picked_up', '2024-02-05 09:10:00', 'Toronto'),
(36, 'in_transit', '2024-02-06 13:40:00', 'Ottawa'),
(36, 'arrived', '2024-02-07 12:00:00', 'Montreal'),
(36, 'delivered', '2024-02-07 17:35:00', 'Montreal'),

-- Shipment 37 (delivered)
(37, 'picked_up', '2024-02-10 09:30:00', 'Calgary'),
(37, 'in_transit', '2024-02-11 14:00:00', 'Regina'),
(37, 'arrived', '2024-02-12 11:45:00', 'Winnipeg'),
(37, 'delivered', '2024-02-12 17:05:00', 'Winnipeg'),

-- Shipment 38 (delivered)
(38, 'picked_up', '2024-02-15 09:15:00', 'Toronto'),
(38, 'in_transit', '2024-02-16 14:10:00', 'Ottawa'),
(38, 'arrived', '2024-02-17 12:20:00', 'Montreal'),
(38, 'delivered', '2024-02-17 17:30:00', 'Montreal'),

-- Shipment 39 (in_transit)
(39, 'picked_up', '2024-02-20 09:05:00', 'Vancouver'),
(39, 'in_transit', '2024-02-21 14:20:00', 'Kelowna'),
(39, 'arrived', '2024-02-22 12:00:00', 'Calgary'),

-- Shipment 40 (delivered)
(40, 'picked_up', '2024-03-01 08:50:00', 'Toronto'),
(40, 'in_transit', '2024-03-02 14:00:00', 'Ottawa'),
(40, 'arrived', '2024-03-03 12:30:00', 'Montreal'),
(40, 'delivered', '2024-03-03 17:40:00', 'Montreal'),

-- Shipment 41 (delivered)
(41, 'picked_up', '2024-03-05 09:12:00', 'Calgary'),
(41, 'in_transit', '2024-03-06 14:30:00', 'Regina'),
(41, 'arrived', '2024-03-07 11:55:00', 'Winnipeg'),
(41, 'delivered', '2024-03-07 17:20:00', 'Winnipeg'),

-- Shipment 42 (delivered)
(42, 'picked_up', '2024-03-10 08:45:00', 'Toronto'),
(42, 'in_transit', '2024-03-11 13:55:00', 'Ottawa'),
(42, 'arrived', '2024-03-12 12:00:00', 'Montreal'),
(42, 'delivered', '2024-03-12 17:05:00', 'Montreal'),

-- Shipment 43 (delivered)
(43, 'picked_up', '2024-03-15 09:05:00', 'Vancouver'),
(43, 'in_transit', '2024-03-16 14:20:00', 'Kamloops'),
(43, 'arrived', '2024-03-17 12:15:00', 'Calgary'),
(43, 'delivered', '2024-03-17 17:35:00', 'Edmonton'),

-- Shipment 44 (in_transit)
(44, 'picked_up', '2024-03-20 09:25:00', 'Toronto'),
(44, 'in_transit', '2024-03-21 14:10:00', 'Ottawa'),
(44, 'arrived', '2024-03-22 12:30:00', 'Montreal'),

-- Shipment 45 (delivered)
(45, 'picked_up', '2024-03-25 09:12:00', 'Calgary'),
(45, 'in_transit', '2024-03-26 14:00:00', 'Regina'),
(45, 'arrived', '2024-03-27 12:05:00', 'Winnipeg'),
(45, 'delivered', '2024-03-27 17:20:00', 'Winnipeg'),

-- Shipment 46 (delivered)
(46, 'picked_up', '2024-04-01 08:55:00', 'Toronto'),
(46, 'in_transit', '2024-04-02 14:45:00', 'Ottawa'),
(46, 'arrived', '2024-04-03 12:15:00', 'Montreal'),
(46, 'delivered', '2024-04-03 17:40:00', 'Montreal'),

-- Shipment 47 (delivered)
(47, 'picked_up', '2024-04-05 09:05:00', 'Vancouver'),
(47, 'in_transit', '2024-04-06 14:20:00', 'Kelowna'),
(47, 'arrived', '2024-04-07 12:10:00', 'Calgary'),
(47, 'delivered', '2024-04-08 16:55:00', 'Edmonton'),

-- Shipment 48 (in_transit)
(48, 'picked_up', '2024-04-10 09:15:00', 'Toronto'),
(48, 'in_transit', '2024-04-11 14:00:00', 'Kingston'),
(48, 'arrived', '2024-04-12 12:25:00', 'Ottawa'),

-- Shipment 49 (delivered)
(49, 'picked_up', '2024-04-15 08:50:00', 'Calgary'),
(49, 'in_transit', '2024-04-16 14:10:00', 'Regina'),
(49, 'arrived', '2024-04-17 11:40:00', 'Winnipeg'),
(49, 'delivered', '2024-04-17 17:30:00', 'Winnipeg'),

-- Shipment 50 (pending)
(50, 'picked_up', '2024-04-20 09:00:00', 'Vancouver'),

-- Shipment 51 (delivered)
(51, 'picked_up', '2024-04-25 09:15:00', 'Toronto'),
(51, 'in_transit', '2024-04-26 14:00:00', 'Ottawa'),
(51, 'arrived', '2024-04-27 12:10:00', 'Montreal'),
(51, 'delivered', '2024-04-27 17:40:00', 'Montreal'),

-- Shipment 52 (delivered)
(52, 'picked_up', '2024-04-30 08:55:00', 'Vancouver'),
(52, 'in_transit', '2024-05-01 14:20:00', 'Kelowna'),
(52, 'arrived', '2024-05-02 11:55:00', 'Calgary'),
(52, 'delivered', '2024-05-02 17:30:00', 'Edmonton'),

-- Shipment 53 (delivered)
(53, 'picked_up', '2024-05-05 09:10:00', 'Toronto'),
(53, 'in_transit', '2024-05-06 14:25:00', 'Kingston'),
(53, 'arrived', '2024-05-07 12:05:00', 'Ottawa'),
(53, 'delivered', '2024-05-07 17:10:00', 'Ottawa'),

-- Shipment 54 (in_transit)
(54, 'picked_up', '2024-05-10 09:30:00', 'Calgary'),
(54, 'in_transit', '2024-05-11 14:05:00', 'Regina'),
(54, 'arrived', '2024-05-12 12:25:00', 'Winnipeg'),

-- Shipment 55 (pending)
(55, 'picked_up', '2024-05-14 08:55:00', 'Halifax'),

-- Shipment 56 (delivered)
(56, 'picked_up', '2024-05-20 09:05:00', 'Toronto'),
(56, 'in_transit', '2024-05-21 14:10:00', 'Ottawa'),
(56, 'arrived', '2024-05-22 12:15:00', 'Montreal'),
(56, 'delivered', '2024-05-22 17:45:00', 'Montreal'),

-- Shipment 57 (delivered)
(57, 'picked_up', '2024-05-25 08:50:00', 'Edmonton'),
(57, 'in_transit', '2024-05-26 14:20:00', 'Calgary'),
(57, 'arrived', '2024-05-27 12:00:00', 'Regina'),
(57, 'delivered', '2024-05-27 17:35:00', 'Winnipeg'),

-- Shipment 58 (delivered)
(58, 'picked_up', '2024-06-01 09:15:00', 'Toronto'),
(58, 'in_transit', '2024-06-02 13:55:00', 'Ottawa'),
(58, 'arrived', '2024-06-03 12:10:00', 'Montreal'),
(58, 'delivered', '2024-06-03 17:30:00', 'Montreal'),

-- Shipment 59 (in_transit)
(59, 'picked_up', '2024-06-05 09:20:00', 'Vancouver'),
(59, 'in_transit', '2024-06-06 14:10:00', 'Kamloops'),
(59, 'arrived', '2024-06-07 12:25:00', 'Calgary'),

-- Shipment 60 (delivered)
(60, 'picked_up', '2024-06-10 09:05:00', 'Toronto'),
(60, 'in_transit', '2024-06-11 14:00:00', 'Ottawa'),
(60, 'arrived', '2024-06-12 12:20:00', 'Montreal'),
(60, 'delivered', '2024-06-12 17:50:00', 'Montreal'),

-- Shipment 61 (delivered)
(61, 'picked_up', '2024-06-15 08:55:00', 'Calgary'),
(61, 'in_transit', '2024-06-16 14:30:00', 'Regina'),
(61, 'arrived', '2024-06-17 11:55:00', 'Winnipeg'),
(61, 'delivered', '2024-06-17 17:40:00', 'Winnipeg'),

-- Shipment 62 (delivered)
(62, 'picked_up', '2024-06-20 09:10:00', 'Toronto'),
(62, 'in_transit', '2024-06-21 13:50:00', 'Ottawa'),
(62, 'arrived', '2024-06-22 12:30:00', 'Montreal'),
(62, 'delivered', '2024-06-22 17:10:00', 'Montreal'),

-- Shipment 63 (in_transit)
(63, 'picked_up', '2024-06-25 09:00:00', 'Vancouver'),
(63, 'in_transit', '2024-06-26 14:05:00', 'Kelowna'),
(63, 'arrived', '2024-06-27 12:15:00', 'Calgary'),

-- Shipment 64 (pending)
(64, 'picked_up', '2024-07-01 09:20:00', 'Toronto'),

-- Shipment 65 (delivered)
(65, 'picked_up', '2024-07-05 08:45:00', 'Vancouver'),
(65, 'in_transit', '2024-07-06 14:15:00', 'Kamloops'),
(65, 'arrived', '2024-07-07 12:20:00', 'Calgary'),
(65, 'delivered', '2024-07-07 17:50:00', 'Edmonton'),

-- Shipment 66 (delivered)
(66, 'picked_up', '2024-07-10 09:12:00', 'Toronto'),
(66, 'in_transit', '2024-07-11 14:30:00', 'Ottawa'),
(66, 'arrived', '2024-07-12 11:55:00', 'Montreal'),
(66, 'delivered', '2024-07-12 17:25:00', 'Montreal'),

-- Shipment 67 (delivered)
(67, 'picked_up', '2024-07-15 09:05:00', 'Calgary'),
(67, 'in_transit', '2024-07-16 14:00:00', 'Regina'),
(67, 'arrived', '2024-07-17 12:20:00', 'Winnipeg'),
(67, 'delivered', '2024-07-17 17:40:00', 'Winnipeg'),

-- Shipment 68 (delivered)
(68, 'picked_up', '2024-07-20 09:20:00', 'Toronto'),
(68, 'in_transit', '2024-07-21 14:30:00', 'Ottawa'),
(68, 'arrived', '2024-07-22 12:10:00', 'Montreal'),
(68, 'delivered', '2024-07-22 17:45:00', 'Montreal'),

-- Shipment 69 (in_transit)
(69, 'picked_up', '2024-07-25 09:00:00', 'Vancouver'),
(69, 'in_transit', '2024-07-26 14:40:00', 'Kelowna'),
(69, 'arrived', '2024-07-27 12:20:00', 'Calgary'),

-- Shipment 70 (delivered)
(70, 'picked_up', '2024-07-30 09:15:00', 'Toronto'),
(70, 'in_transit', '2024-07-31 14:25:00', 'Ottawa'),
(70, 'arrived', '2024-08-01 12:05:00', 'Montreal'),
(70, 'delivered', '2024-08-01 17:35:00', 'Montreal'),

-- Shipment 71 (delivered)
(71, 'picked_up', '2024-08-05 08:50:00', 'Calgary'),
(71, 'in_transit', '2024-08-06 14:15:00', 'Regina'),
(71, 'arrived', '2024-08-07 12:20:00', 'Winnipeg'),
(71, 'delivered', '2024-08-07 17:55:00', 'Winnipeg'),

-- Shipment 72 (delivered)
(72, 'picked_up', '2024-08-10 09:10:00', 'Toronto'),
(72, 'in_transit', '2024-08-11 14:05:00', 'Ottawa'),
(72, 'arrived', '2024-08-12 12:15:00', 'Montreal'),
(72, 'delivered', '2024-08-12 17:40:00', 'Montreal'),

-- Shipment 73 (in_transit)
(73, 'picked_up', '2024-08-15 09:05:00', 'Vancouver'),
(73, 'in_transit', '2024-08-16 14:25:00', 'Kelowna'),
(73, 'arrived', '2024-08-17 12:15:00', 'Calgary'),

-- Shipment 74 (delivered)
(74, 'picked_up', '2024-08-20 09:25:00', 'Toronto'),
(74, 'in_transit', '2024-08-21 14:10:00', 'Ottawa'),
(74, 'arrived', '2024-08-22 12:00:00', 'Montreal'),
(74, 'delivered', '2024-08-22 17:40:00', 'Montreal'),

-- Shipment 75 (delivered)
(75, 'picked_up', '2024-08-25 09:05:00', 'Calgary'),
(75, 'in_transit', '2024-08-26 14:20:00', 'Regina'),
(75, 'arrived', '2024-08-27 12:25:00', 'Winnipeg'),
(75, 'delivered', '2024-08-27 17:35:00', 'Winnipeg'),

-- Shipment 76 (delivered)
(76, 'picked_up', '2024-09-01 09:10:00', 'Toronto'),
(76, 'in_transit', '2024-09-02 14:00:00', 'Ottawa'),
(76, 'arrived', '2024-09-03 12:10:00', 'Montreal'),
(76, 'delivered', '2024-09-03 17:50:00', 'Montreal'),

-- Shipment 77 (delivered)
(77, 'picked_up', '2024-09-05 09:15:00', 'Vancouver'),
(77, 'in_transit', '2024-09-06 14:40:00', 'Kelowna'),
(77, 'arrived', '2024-09-07 12:20:00', 'Calgary'),
(77, 'delivered', '2024-09-07 17:25:00', 'Edmonton'),

-- Shipment 78 (pending)
(78, 'picked_up', '2024-09-10 09:30:00', 'Toronto'),

-- Shipment 79 (delivered)
(79, 'picked_up', '2024-09-12 09:10:00', 'Calgary'),
(79, 'in_transit', '2024-09-13 14:25:00', 'Regina'),
(79, 'arrived', '2024-09-14 12:10:00', 'Winnipeg'),
(79, 'delivered', '2024-09-14 17:45:00', 'Winnipeg'),

-- Shipment 80 (delivered)
(80, 'picked_up', '2024-09-15 09:20:00', 'Toronto'),
(80, 'in_transit', '2024-09-16 14:35:00', 'Ottawa'),
(80, 'arrived', '2024-09-17 12:15:00', 'Montreal'),
(80, 'delivered', '2024-09-17 17:40:00', 'Montreal'),

-- Shipment 81 (delivered)
(81, 'picked_up', '2024-09-20 09:05:00', 'Vancouver'),
(81, 'in_transit', '2024-09-21 14:30:00', 'Kelowna'),
(81, 'arrived', '2024-09-22 12:05:00', 'Calgary'),
(81, 'delivered', '2024-09-22 17:50:00', 'Edmonton'),

-- Shipment 82 (delivered)
(82, 'picked_up', '2024-09-25 09:15:00', 'Toronto'),
(82, 'in_transit', '2024-09-26 14:10:00', 'Ottawa'),
(82, 'arrived', '2024-09-27 12:20:00', 'Montreal'),
(82, 'delivered', '2024-09-27 17:40:00', 'Montreal'),

-- Shipment 83 (cancelled)
(83, 'picked_up', '2024-09-30 08:40:00', 'Calgary'),

-- Shipment 84 (delivered)
(84, 'picked_up', '2024-10-02 09:20:00', 'Toronto'),
(84, 'in_transit', '2024-10-03 14:30:00', 'Ottawa'),
(84, 'arrived', '2024-10-04 12:10:00', 'Montreal'),
(84, 'delivered', '2024-10-04 17:50:00', 'Montreal'),

-- Shipment 85 (exception)
(85, 'picked_up', '2024-10-05 09:10:00', 'Vancouver'),
(85, 'in_transit', '2024-10-06 14:20:00', 'Kelowna'),
(85, 'exception', '2024-10-07 12:25:00', 'Calgary');

/* XML for Shipments */

INSERT INTO supply_chain_db.shipment_documents (shipment_id, xml_data) VALUES
(1, '<document><shipmentId>1</shipmentId><createdAt>2023-01-04</createdAt><note>Shipment document generated</note></document>'),
(2, '<document><shipmentId>2</shipmentId><createdAt>2023-02-10</createdAt><note>Shipment document generated</note></document>'),
(3, '<document><shipmentId>3</shipmentId><createdAt>2023-03-02</createdAt><note>Shipment document generated</note></document>'),
(4, '<document><shipmentId>4</shipmentId><createdAt>2023-03-15</createdAt><note>Shipment document generated</note></document>'),
(5, '<document><shipmentId>5</shipmentId><createdAt>2023-04-05</createdAt><note>Shipment document generated</note></document>'),
(6, '<document><shipmentId>6</shipmentId><createdAt>2023-05-02</createdAt><note>Shipment document generated</note></document>'),
(7, '<document><shipmentId>7</shipmentId><createdAt>2023-05-11</createdAt><note>Shipment document generated</note></document>'),
(8, '<document><shipmentId>8</shipmentId><createdAt>2023-06-01</createdAt><note>Shipment document generated</note></document>'),
(9, '<document><shipmentId>9</shipmentId><createdAt>2023-06-15</createdAt><note>Shipment document generated</note></document>'),
(10, '<document><shipmentId>10</shipmentId><createdAt>2023-06-20</createdAt><note>Shipment document generated</note></document>'),

(11, '<document><shipmentId>11</shipmentId><createdAt>2023-07-05</createdAt><note>Shipment document generated</note></document>'),
(12, '<document><shipmentId>12</shipmentId><createdAt>2023-07-15</createdAt><note>Shipment document generated</note></document>'),
(13, '<document><shipmentId>13</shipmentId><createdAt>2023-08-02</createdAt><note>Shipment document generated</note></document>'),
(14, '<document><shipmentId>14</shipmentId><createdAt>2023-08-20</createdAt><note>Shipment document generated</note></document>'),
(15, '<document><shipmentId>15</shipmentId><createdAt>2023-09-01</createdAt><note>Shipment document generated</note></document>'),
(16, '<document><shipmentId>16</shipmentId><createdAt>2023-09-10</createdAt><note>Shipment document generated</note></document>'),
(17, '<document><shipmentId>17</shipmentId><createdAt>2023-09-20</createdAt><note>Shipment document generated</note></document>'),
(18, '<document><shipmentId>18</shipmentId><createdAt>2023-10-02</createdAt><note>Shipment document generated</note></document>'),
(19, '<document><shipmentId>19</shipmentId><createdAt>2023-10-10</createdAt><note>Shipment document generated</note></document>'),
(20, '<document><shipmentId>20</shipmentId><createdAt>2023-10-15</createdAt><note>Shipment document generated</note></document>'),

(21, '<document><shipmentId>21</shipmentId><createdAt>2023-10-20</createdAt><note>Shipment document generated</note></document>'),
(22, '<document><shipmentId>22</shipmentId><createdAt>2023-10-25</createdAt><note>Shipment document generated</note></document>'),
(23, '<document><shipmentId>23</shipmentId><createdAt>2023-11-01</createdAt><note>Shipment document generated</note></document>'),
(24, '<document><shipmentId>24</shipmentId><createdAt>2023-11-05</createdAt><note>Shipment document generated</note></document>'),
(25, '<document><shipmentId>25</shipmentId><createdAt>2023-11-10</createdAt><note>Shipment document generated</note></document>'),
(26, '<document><shipmentId>26</shipmentId><createdAt>2023-11-15</createdAt><note>Shipment document generated</note></document>'),
(27, '<document><shipmentId>27</shipmentId><createdAt>2023-11-20</createdAt><note>Shipment document generated</note></document>'),
(28, '<document><shipmentId>28</shipmentId><createdAt>2023-12-01</createdAt><note>Shipment document generated</note></document>'),
(29, '<document><shipmentId>29</shipmentId><createdAt>2023-12-10</createdAt><note>Shipment document generated</note></document>'),
(30, '<document><shipmentId>30</shipmentId><createdAt>2024-01-05</createdAt><note>Shipment document generated</note></document>'),
(31, '<document><shipmentId>31</shipmentId><createdAt>2024-01-10</createdAt><note>Shipment document generated</note></document>'),
(32, '<document><shipmentId>32</ShipmentId><createdAt>2024-01-15</createdAt><note>Shipment document generated</note></document>'),
(33, '<document><shipmentId>33</shipmentId><createdAt>2024-01-20</createdAt><note>Shipment document generated</note></document>'),
(34, '<document><shipmentId>34</shipmentId><createdAt>2024-01-25</createdAt><note>Shipment document generated</note></document>'),
(35, '<document><shipmentId>35</shipmentId><createdAt>2024-02-01</createdAt><note>Shipment document generated</note></document>'),
(36, '<document><shipmentId>36</shipmentId><createdAt>2024-02-05</createdAt><note>Shipment document generated</note></document>'),
(37, '<document><shipmentId>37</shipmentId><createdAt>2024-02-10</createdAt><note>Shipment document generated</note></document>'),
(38, '<document><shipmentId>38</shipmentId><createdAt>2024-02-15</createdAt><note>Shipment document generated</note></document>'),
(39, '<document><shipmentId>39</shipmentId><createdAt>2024-02-20</createdAt><note>Shipment document generated</note></document>'),
(40, '<document><shipmentId>40</shipmentId><createdAt>2024-02-25</createdAt><note>Shipment document generated</note></document>'),

(41, '<document><shipmentId>41</shipmentId><createdAt>2024-03-01</createdAt><note>Shipment document generated</note></document>'),
(42, '<document><shipmentId>42</shipmentId><createdAt>2024-03-05</createdAt><note>Shipment document generated</note></document>'),
(43, '<document><shipmentId>43</shipmentId><createdAt>2024-03-10</createdAt><note>Shipment document generated</note></document>'),
(44, '<document><shipmentId>44</shipmentId><createdAt>2024-03-15</createdAt><note>Shipment document generated</note></document>'),
(45, '<document><shipmentId>45</shipmentId><createdAt>2024-03-20</createdAt><note>Shipment document generated</note></document>'),
(46, '<document><shipmentId>46</shipmentId><createdAt>2024-03-25</createdAt><note>Shipment document generated</note></document>'),
(47, '<document><shipmentId>47</shipmentId><createdAt>2024-03-30</createdAt><note>Shipment document generated</note></document>'),
(48, '<document><shipmentId>48</shipmentId><createdAt>2024-04-02</createdAt><note>Shipment document generated</note></document>'),
(49, '<document><shipmentId>49</shipmentId><createdAt>2024-04-05</createdAt><note>Shipment document generated</note></document>'),
(50, '<document><shipmentId>50</shipmentId><createdAt>2024-04-10</createdAt><note>Shipment document generated</note></document>'),

(51, '<document><shipmentId>51</shipmentId><createdAt>2024-04-15</createdAt><note>Shipment document generated</note></document>'),
(52, '<document><shipmentId>52</shipmentId><createdAt>2024-04-20</createdAt><note>Shipment document generated</note></document>'),
(53, '<document><shipmentId>53</shipmentId><createdAt>2024-04-25</createdAt><note>Shipment document generated</note></document>'),
(54, '<document><shipmentId>54</shipmentId><createdAt>2024-04-30</createdAt><note>Shipment document generated</note></document>'),
(55, '<document><shipmentId>55</shipmentId><createdAt>2024-05-05</createdAt><note>Shipment document generated</note></document>'),
(56, '<document><shipmentId>56</shipmentId><createdAt>2024-05-10</createdAt><note>Shipment document generated</note></document>'),
(57, '<document><shipmentId>57</shipmentId><createdAt>2024-05-15</createdAt><note>Shipment document generated</note></document>'),
(58, '<document><shipmentId>58</shipmentId><createdAt>2024-05-20</createdAt><note>Shipment document generated</note></document>'),
(59, '<document><shipmentId>59</shipmentId><createdAt>2024-05-25</createdAt><note>Shipment document generated</note></document>'),
(60, '<document><shipmentId>60</shipmentId><createdAt>2024-06-01</createdAt><note>Shipment document generated</note></document>'),
(61, '<document><shipmentId>61</shipmentId><createdAt>2024-06-05</createdAt><note>Shipment document generated</note></document>'),
(62, '<document><shipmentId>62</shipmentId><createdAt>2024-06-10</createdAt><note>Shipment document generated</note></document>'),
(63, '<document><shipmentId>63</shipmentId><createdAt>2024-06-15</createdAt><note>Shipment document generated</note></document>'),
(64, '<document><shipmentId>64</shipmentId><createdcreatedAt>2024-06-20</createdAt><note>Shipment document generated</note></document>'),
(65, '<document><shipmentId>65</shipmentId><createdAt>2024-06-25</createdAt><note>Shipment document generated</note></document>'),
(66, '<document><shipmentId>66</shipmentId><createdAt>2024-07-01</createdAt><note>Shipment document generated</note></document>'),
(67, '<document><shipmentId>67</shipmentId><createdAt>2024-07-05</createdAt><note>Shipment document generated</note></document>'),
(68, '<document><shipmentId>68</shipmentId><createdAt>2024-07-10</createdAt><note>Shipment document generated</note></document>'),
(69, '<document><shipmentId>69</shipmentId><createdAt>2024-07-15</createdAt><note>Shipment document generated</note></document>'),
(70, '<document><shipmentId>70</shipmentId><createdAt>2024-07-20</createdAt><note>Shipment document generated</note></document>'),

(71, '<document><shipmentId>71</shipmentId><createdAt>2024-07-25</createdAt><note>Shipment document generated</note></document>'),
(72, '<document><shipmentId>72</shipmentId><createdAt>2024-07-30</createdAt><note>Shipment document generated</note></document>'),
(73, '<document><shipmentId>73</shipmentId><createdAt>2024-08-02</createdAt><note>Shipment document generated</note></document>'),
(74, '<document><shipmentId>74</shipmentId><createdAt>2024-08-05</createdAt><note>Shipment document generated</note></document>'),
(75, '<document><shipmentId>75</shipmentId><createdAt>2024-08-10</createdAt><note>Shipment document generated</note></document>'),
(76, '<document><shipmentId>76</shipmentId><createdAt>2024-08-15</createdAt><note>Shipment document generated</note></document>'),
(77, '<document><shipmentId>77</shipmentId><createdAt>2024-08-20</createdAt><note>Shipment document generated</note></document>'),
(78, '<document><shipmentId>78</shipmentId><createdAt>2024-08-25</createdAt><note>Shipment document generated</note></document>'),
(79, '<document><shipmentId>79</shipmentId><createdAt>2024-08-30</createdAt><note>Shipment document generated</note></document>'),
(80, '<document><shipmentId>80</shipmentId><createdAt>2024-09-02</createdAt><note>Shipment document generated</note></document>'),

(81, '<document><shipmentId>81</shipmentId><createdAt>2024-09-05</createdAt><note>Shipment document generated</note></document>'),
(82, '<document><shipmentId>82</shipmentId><createdAt>2024-09-10</createdAt><note>Shipment document generated</note></document>'),
(83, '<document><shipmentId>83</shipmentId><createdAt>2024-09-15</createdAt><note>Shipment document generated</note></document>'),
(84, '<document><shipmentId>84</shipmentId><createdAt>2024-09-20</createdAt><note>Shipment document generated</note></document>'),
(85, '<document><shipmentId>85</shipmentId><createdAt>2024-09-25</createdAt><note>Shipment document generated</note></document>');

/* INSERT JSON FOR PACKAGE_SENSORS */

INSERT INTO supply_chain_db.package_sensors (package_id, sensor_data) VALUES
(1, '{"temperature": 3.9, "humidity": 60, "impact": false, "battery": 92, "alerts": []}'),
(2, '{"temperature": 4.2, "humidity": 58, "impact": false, "battery": 88, "alerts": []}'),
(3, '{"temperature": 5.1, "humidity": 63, "impact": false, "battery": 90, "alerts": []}'),
(4, '{"temperature": 3.7, "humidity": 57, "impact": false, "battery": 84, "alerts": []}'),
(5, '{"temperature": 4.0, "humidity": 61, "impact": false, "battery": 79, "alerts": []}'),
(6, '{"temperature": 3.8, "humidity": 59, "impact": false, "battery": 81, "alerts": []}'),
(7, '{"temperature": 4.3, "humidity": 62, "impact": false, "battery": 77, "alerts": []}'),
(8, '{"temperature": 4.1, "humidity": 60, "impact": false, "battery": 83, "alerts": []}'),
(9, '{"temperature": 3.6, "humidity": 58, "impact": false, "battery": 89, "alerts": []}'),
(10, '{"temperature": 4.4, "humidity": 63, "impact": false, "battery": 86, "alerts": []}'),

(11, '{"temperature": 3.9, "humidity": 59, "impact": false, "battery": 82, "alerts": []}'),
(12, '{"temperature": 4.5, "humidity": 64, "impact": false, "battery": 91, "alerts": []}'),
(13, '{"temperature": 4.0, "humidity": 60, "impact": false, "battery": 87, "alerts": []}'),
(14, '{"temperature": 3.8, "humidity": 58, "impact": false, "battery": 84, "alerts": []}'),
(15, '{"temperature": 4.2, "humidity": 62, "impact": false, "battery": 90, "alerts": []}'),
(16, '{"temperature": 4.1, "humidity": 61, "impact": false, "battery": 85, "alerts": []}'),
(17, '{"temperature": 3.7, "humidity": 57, "impact": false, "battery": 80, "alerts": []}'),
(18, '{"temperature": 4.3, "humidity": 63, "impact": false, "battery": 88, "alerts": []}'),
(19, '{"temperature": 4.0, "humidity": 60, "impact": false, "battery": 83, "alerts": []}'),
(20, '{"temperature": 3.9, "humidity": 59, "impact": false, "battery": 86, "alerts": []}'),
(21, '{"temperature": 4.1, "humidity": 61, "impact": false, "battery": 90, "alerts": []}'),
(22, '{"temperature": 3.8, "humidity": 59, "impact": false, "battery": 85, "alerts": []}'),
(23, '{"temperature": 4.4, "humidity": 63, "impact": false, "battery": 88, "alerts": []}'),
(24, '{"temperature": 4.0, "humidity": 60, "impact": false, "battery": 87, "alerts": []}'),
(25, '{"temperature": 3.7, "humidity": 58, "impact": false, "battery": 82, "alerts": []}'),
(26, '{"temperature": 4.3, "humidity": 62, "impact": false, "battery": 89, "alerts": []}'),
(27, '{"temperature": 4.2, "humidity": 61, "impact": false, "battery": 91, "alerts": []}'),
(28, '{"temperature": 3.9, "humidity": 59, "impact": false, "battery": 86, "alerts": []}'),
(29, '{"temperature": 4.5, "humidity": 65, "impact": false, "battery": 92, "alerts": []}'),
(30, '{"temperature": 4.0, "humidity": 60, "impact": false, "battery": 83, "alerts": []}'),

(31, '{"temperature": 3.8, "humidity": 58, "impact": false, "battery": 80, "alerts": []}'),
(32, '{"temperature": 4.4, "humidity": 63, "impact": false, "battery": 89, "alerts": []}'),
(33, '{"temperature": 4.1, "humidity": 61, "impact": false, "battery": 90, "alerts": []}'),
(34, '{"temperature": 3.9, "humidity": 59, "impact": true,  "battery": 78, "alerts": ["impact_detected"]}'),
(35, '{"temperature": 4.2, "humidity": 62, "impact": false, "battery": 85, "alerts": []}'),
(36, '{"temperature": 4.0, "humidity": 60, "impact": false, "battery": 82, "alerts": []}'),
(37, '{"temperature": 4.3, "humidity": 63, "impact": false, "battery": 91, "alerts": []}'),
(38, '{"temperature": 3.7, "humidity": 58, "impact": false, "battery": 84, "alerts": []}'),
(39, '{"temperature": 4.4, "humidity": 64, "impact": false, "battery": 87, "alerts": []}'),
(40, '{"temperature": 4.1, "humidity": 61, "impact": false, "battery": 89, "alerts": []}'),

(41, '{"temperature": 3.9, "humidity": 59, "impact": false, "battery": 88, "alerts": []}'),
(42, '{"temperature": 4.5, "humidity": 65, "impact": false, "battery": 92, "alerts": []}'),
(43, '{"temperature": 4.0, "humidity": 60, "impact": false, "battery": 84, "alerts": []}'),
(44, '{"temperature": 3.8, "humidity": 58, "impact": false, "battery": 83, "alerts": []}'),
(45, '{"temperature": 4.3, "humidity": 62, "impact": true,  "battery": 76, "alerts": ["impact_detected"]}'),
(46, '{"temperature": 4.1, "humidity": 61, "impact": false, "battery": 89, "alerts": []}'),
(47, '{"temperature": 3.7, "humidity": 57, "impact": false, "battery": 82, "alerts": []}'),
(48, '{"temperature": 4.4, "humidity": 64, "impact": false, "battery": 90, "alerts": []}'),
(49, '{"temperature": 4.2, "humidity": 62, "impact": false, "battery": 87, "alerts": []}'),
(50, '{"temperature": 3.9, "humidity": 59, "impact": false, "battery": 85, "alerts": []}');

-- ============================================================================
-- SECTION 3: DQL (DATA QUERY LANGUAGE)
-- Advanced Analytics and Machine Learning Dataset Extraction
-- ============================================================================

/* 3.1 MASTER ANALYTICAL QUERY: SLA & COMPLIANCE AUDIT
   Business Goal: Evaluate performance against a strict 3-day delivery promise 
   and verify document compliance (XML) and handling quality (JSON) 
   across customer segments (VIP vs. Regular).*/
   
   WITH Performance_Staging AS (
    -- STEP 1: The "Engine Room"
    -- Here we calculate raw metrics for every single shipment before aggregating.
    SELECT 
        c.customer_type,
        s.shipment_id,
        
        -- A. Time Calculation & Logic
        -- We calculate the exact transit duration.
        DATEDIFF(s.delivery_date, s.shipment_date) AS transit_days,
        
        -- B. SLA Logic (The 3-Day Rule)
        -- If transit is <= 3 days, it scores a 1 (Pass), otherwise 0 (Fail).
        CASE 
            WHEN DATEDIFF(s.delivery_date, s.shipment_date) <= 3 THEN 1.0 
            ELSE 0.0 
        END AS sla_met_flag,
        
        -- C. XML Extraction (Document Audit)
        -- We use LEFT JOIN logic here. If 'xml_data' is NULL, the doc is missing.
        -- If present, we dig into the XML structure to find the 'note' tag.
        CASE 
            WHEN sd.xml_data IS NULL THEN 'MISSING_DOC'
            WHEN ExtractValue(sd.xml_data, '//note') LIKE '%generated%' THEN 'COMPLIANT'
            ELSE 'PENDING_REVIEW' 
        END AS doc_status,
        
        -- D. JSON Extraction (IoT Sensor Data)
        -- We parse the 'sensor_data' column to pull the specific 'battery' key.
        CAST(ps.sensor_data->'$.battery' AS DECIMAL(5,2)) AS battery_health

    FROM customers c
    -- We join tables to link Clients -> Shipments -> Packages -> Sensors
    JOIN shipments s ON c.customer_id = s.receiver_id 
    JOIN packages p ON s.shipment_id = p.shipment_id
    JOIN package_sensors ps ON p.package_id = ps.package_id
    
    -- CRITICAL: We use a LEFT JOIN for documents to capture shipments 
    -- that failed to generate paperwork (auditing gaps).
    LEFT JOIN shipment_documents sd ON s.shipment_id = sd.shipment_id
    
    -- We focus only on completed deliveries for this historical analysis
    WHERE s.status = 'delivered'
)

-- STEP 2: The Executive Summary
-- Aggregating the pre-calculated data into actionable insights.
SELECT 
    customer_type AS 'Segment',
    
    -- 1. Volume Analysis
    COUNT(shipment_id) AS 'Total Shipments',
    
    -- 2. Compliance Audit (From XML logic)
    SUM(CASE WHEN doc_status = 'COMPLIANT' THEN 1 ELSE 0 END) AS 'Docs Verified',
    SUM(CASE WHEN doc_status = 'MISSING_DOC' THEN 1 ELSE 0 END) AS 'Docs Missing',
    
    -- 3. Speed Performance (From Date logic)
    -- We calculate the percentage of shipments meeting the 3-day promise.
    CONCAT(ROUND((SUM(sla_met_flag) / COUNT(shipment_id)) * 100, 1), '%') AS 'On-Time Rate (3 Days)',
    
    -- 4. Benchmarking (Window Function)
    -- Comparing specific segment speed vs. the global company average.
    ROUND(AVG(transit_days), 1) AS 'Avg Days',
    ROUND(AVG(AVG(transit_days)) OVER(), 1) AS 'Global Company Avg',
    
    -- 5. Quality Assurance (From JSON logic)
    ROUND(AVG(battery_health), 1) AS 'Avg Battery %'

FROM Performance_Staging
GROUP BY customer_type;

/* -------------------------------------------------------------------------
   3.2 MACHINE LEARNING DATASET EXTRACTION
   The following queries extract raw, cleaned features for Python modeling.
   ------------------------------------------------------------------------- */

-- DATASET 1: CLASSIFICATION - "The On-Time Oracle"
-- Objective: Predict binary delay risk (0/1) based on route history and external factors.

SELECT 
    s.shipment_id,
    r.route_id,
    
    -- Feature 1: Vehicle Capacity (Heavy vs Light load)
    v.capacity_kg,
    
    -- Feature 2: Seasonality (Month of year)
    MONTH(s.shipment_date) AS shipping_month,
    
    -- Feature 3: Route Complexity (Baseline)
    -- We calculate the average time for this specific route across all history
    ROUND(AVG(DATEDIFF(s.delivery_date, s.shipment_date)) 
        OVER(PARTITION BY r.route_id), 2) AS historical_route_avg_days,
    
    -- Feature 4: External Risk Factors (Text Mining)
    -- Checking if 'Traffic' or 'Weather' was mentioned in tracking logs for this route
    MAX(CASE 
        WHEN te.location LIKE '%Traffic%' OR te.location LIKE '%Weather%' THEN 1 
        ELSE 0 
    END) AS has_external_risk_alert,

    -- Target Variable: 1 if delivery took > 5 days, else 0
    CASE 
        WHEN DATEDIFF(s.delivery_date, s.shipment_date) > 5 THEN 1 
        ELSE 0 
    END AS target_is_late

FROM shipments s
JOIN routes r ON s.route_id = r.route_id
JOIN transporters t ON s.transporter_id = t.transporter_id
JOIN vehicles v ON t.transporter_id = v.transporter_id
LEFT JOIN tracking_events te ON s.shipment_id = te.shipment_id
WHERE s.status = 'delivered'
GROUP BY s.shipment_id, r.route_id, v.capacity_kg, s.shipment_date, s.delivery_date;

-- DATASET 2: TIME SERIES - "Future Volume Forecaster"
-- Objective: Forecast weekly shipment volume using rolling averages.

WITH DailyVolume AS (
    -- Step 1: Aggregate raw counts per day
    SELECT 
        s.shipment_date AS log_date,
        COUNT(s.shipment_id) AS daily_count
    FROM shipments s
    GROUP BY s.shipment_date
)

-- Step 2: Apply Window Functions for Trends
SELECT 
    log_date,
    
    -- Feature 1: Day of Week (1=Sunday, etc.) for seasonality
    DAYOFWEEK(log_date) AS day_of_week,
    
    -- Feature 2: Weekend Flag (Is it a holiday/weekend?)
    CASE WHEN DAYOFWEEK(log_date) IN (1, 7) THEN 1 ELSE 0 END AS is_weekend,
    
    -- Feature 3: 7-Day Rolling Average (Smoothing)
    -- Calculates average of the current row plus the previous 6 days
    ROUND(
        AVG(daily_count) OVER(
            ORDER BY log_date 
            ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
        ), 2
    ) AS rolling_7d_avg,
    
    -- Target Variable: The actual volume to predict
    daily_count AS target_shipment_count

FROM DailyVolume
ORDER BY log_date ASC;

-- DATASET 3: REGRESSION - "Sensor Health Monitor"
-- Objective: Predict remaining battery life based on trip duration and environment.

SELECT 
    p.package_id,
    
    -- Feature 1: Trip Duration in Hours
    TIMESTAMPDIFF(HOUR, s.shipment_date, s.delivery_date) AS trip_duration_hours,
    
    -- Feature 2: Environmental Stress (Temperature from JSON)
    -- Cold temps often drain batteries faster
    CAST(ps.sensor_data->'$.temperature' AS DECIMAL(4,2)) AS avg_temp,
    
    -- Feature 3: Environmental Stress (Humidity from JSON)
    CAST(ps.sensor_data->'$.humidity' AS DECIMAL(4,2)) AS humidity_exposure,
    
    -- Feature 4: Impact Events
    -- Did the package suffer shock? (true/false converted to 1/0)
    CASE 
        WHEN ps.sensor_data->'$.impact' = 'true' THEN 1 
        ELSE 0 
    END AS impact_detected,

    -- Target Variable: The battery level recorded at destination
    CAST(ps.sensor_data->'$.battery' AS UNSIGNED) AS target_final_battery_level

FROM packages p
JOIN shipments s ON p.shipment_id = s.shipment_id
JOIN package_sensors ps ON p.package_id = ps.package_id
WHERE s.status = 'delivered'
  AND ps.sensor_data IS NOT NULL;
   
   
   