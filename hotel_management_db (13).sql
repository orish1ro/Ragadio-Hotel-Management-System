-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: May 22, 2026 at 03:23 PM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `hotel_management_db`
--

DELIMITER $$
--
-- Procedures
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `CancelReservation` (IN `p_reservation_id` INT, IN `p_guest_id` INT)   BEGIN
    DECLARE v_status VARCHAR(50);
    DECLARE v_room_id INT;

    SELECT Status, ROOM_ID INTO v_status, v_room_id
    FROM reservation
    WHERE RESERVATION_ID = p_reservation_id
      AND GUEST_ID = p_guest_id;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Reservation not found or does not belong to this guest.';
    ELSEIF v_status != 'Pending' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Only Pending reservations can be cancelled.';
    ELSE
        UPDATE reservation
        SET Status = 'Cancelled', updated_at = NOW()
        WHERE RESERVATION_ID = p_reservation_id;

        UPDATE room
        SET Status = 'Available', updated_at = NOW()
        WHERE ROOM_ID = v_room_id;

        SELECT 'Reservation cancelled successfully.' AS Message;
    END IF;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `GetGuestHistory` (IN `p_guest_id` INT)   BEGIN
    SELECT
        res.RESERVATION_ID,
        res.Check_In_Date,
        res.Check_Out_Date,
        DATEDIFF(res.Check_Out_Date, res.Check_In_Date) AS Nights,
        res.Status          AS Reservation_Status,
        r.Room_Number,
        r.Room_Type,
        r.Price_Per_Night,
        p.Amount            AS Amount_Paid,
        p.Payment_Method,
        p.Payment_Status,
        p.Payment_Date,
        CONCAT(s.First_Name, ' ', s.Last_Name) AS Handled_By
    FROM reservation res
    JOIN room  r ON res.ROOM_ID  = r.ROOM_ID
    LEFT JOIN payment p ON p.RESERVATION_ID = res.RESERVATION_ID
    LEFT JOIN staff   s ON res.STAFF_ID     = s.STAFF_ID
    WHERE res.GUEST_ID = p_guest_id
    ORDER BY res.RESERVATION_ID DESC;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `GetMonthlyRevenue` (IN `p_year` INT, IN `p_month` INT)   BEGIN
    SELECT
        res.RESERVATION_ID,
        CONCAT(g.First_Name, ' ', g.Last_Name) AS Guest_Name,
        r.Room_Number,
        r.Room_Type,
        res.Check_In_Date,
        res.Check_Out_Date,
        p.Amount,
        p.Payment_Method,
        p.Payment_Status
    FROM payment p
    JOIN reservation res ON p.RESERVATION_ID = res.RESERVATION_ID
    JOIN guest g         ON res.GUEST_ID      = g.GUEST_ID
    JOIN room  r         ON res.ROOM_ID       = r.ROOM_ID
    WHERE YEAR(p.Payment_Date)  = p_year
      AND MONTH(p.Payment_Date) = p_month
      AND res.Status IN ('Confirmed', 'Booked', 'Checked Out')
    ORDER BY p.Payment_Date ASC;

    -- Summary row
    SELECT
        COUNT(*)   AS Total_Bookings,
        SUM(p.Amount) AS Total_Revenue
    FROM payment p
    JOIN reservation res ON p.RESERVATION_ID = res.RESERVATION_ID
    WHERE YEAR(p.Payment_Date)  = p_year
      AND MONTH(p.Payment_Date) = p_month
      AND res.Status IN ('Confirmed', 'Booked', 'Checked Out');
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `GetRoomOccupancyReport` (IN `p_from` DATE, IN `p_to` DATE)   BEGIN
    SELECT
        r.Room_Number,
        r.Room_Type,
        COUNT(res.RESERVATION_ID)                     AS Times_Booked,
        SUM(DATEDIFF(
            LEAST(res.Check_Out_Date, p_to),
            GREATEST(res.Check_In_Date, p_from)
        ))                                             AS Total_Nights_Occupied,
        DATEDIFF(p_to, p_from)                        AS Total_Days_In_Period,
        ROUND(
            SUM(DATEDIFF(
                LEAST(res.Check_Out_Date, p_to),
                GREATEST(res.Check_In_Date, p_from)
            )) / DATEDIFF(p_to, p_from) * 100, 2
        )                                              AS Occupancy_Rate_Pct
    FROM room r
    LEFT JOIN reservation res
        ON  res.ROOM_ID        = r.ROOM_ID
        AND res.Status        IN ('Confirmed', 'Booked', 'Checked Out')
        AND res.Check_In_Date  < p_to
        AND res.Check_Out_Date > p_from
    GROUP BY r.ROOM_ID, r.Room_Number, r.Room_Type
    ORDER BY Occupancy_Rate_Pct DESC;
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Stand-in structure for view `available_rooms_view`
-- (See below for the actual view)
--
CREATE TABLE `available_rooms_view` (
`ROOM_ID` bigint(20) unsigned
,`Room_Number` varchar(10)
,`Room_Type` varchar(50)
,`Price_Per_Night` decimal(10,2)
,`Capacity` int(11)
,`Picture_Url` varchar(255)
,`cleaning_status` varchar(50)
);

-- --------------------------------------------------------

--
-- Table structure for table `guest`
--

CREATE TABLE `guest` (
  `GUEST_ID` bigint(20) UNSIGNED NOT NULL,
  `First_Name` varchar(100) NOT NULL,
  `Last_Name` varchar(100) NOT NULL,
  `Email` varchar(150) NOT NULL,
  `Phone_Number` varchar(20) DEFAULT NULL,
  `Password` varchar(250) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `guest`
--

INSERT INTO `guest` (`GUEST_ID`, `First_Name`, `Last_Name`, `Email`, `Phone_Number`, `Password`, `created_at`, `updated_at`) VALUES
(1, 'RUSSEL', 'RAGADIO', 'user1@gmail.com', '09638227636', '$2y$12$cfGMIGo4fzHStWMnjPSoOupgBXYEB1N8Qobx7vDhb.9wy1eVivzYG', NULL, NULL),
(2, 'Russel', 'Ragadio', 'russeljohnlasapragadio@gmail.com', '09660779634', '$2y$12$ukobeKGmi0t1P0SB2dKj3uxXtoz8m6IjGcYnEGArFjOS8SvTWVSoW', NULL, NULL);

-- --------------------------------------------------------

--
-- Stand-in structure for view `guest_reservations_view`
-- (See below for the actual view)
--
CREATE TABLE `guest_reservations_view` (
`RESERVATION_ID` bigint(20) unsigned
,`Reservation_Status` varchar(50)
,`Check_In_Date` date
,`Check_Out_Date` date
,`Total_Amount` decimal(10,2)
,`Nights` int(7)
,`GUEST_ID` bigint(20) unsigned
,`Guest_Name` varchar(201)
,`Guest_Email` varchar(150)
,`Guest_Phone` varchar(20)
,`ROOM_ID` bigint(20) unsigned
,`Room_Number` varchar(10)
,`Room_Type` varchar(50)
,`Price_Per_Night` decimal(10,2)
,`Payment_Status` varchar(50)
,`Payment_Method` varchar(50)
,`Amount_Paid` decimal(10,2)
,`Confirmed_By` varchar(201)
);

-- --------------------------------------------------------

--
-- Stand-in structure for view `housekeeping_view`
-- (See below for the actual view)
--
CREATE TABLE `housekeeping_view` (
`ROOM_ID` bigint(20) unsigned
,`Room_Number` varchar(10)
,`Room_Type` varchar(50)
,`cleaning_status` varchar(50)
,`Room_Status` varchar(50)
,`Last_Checkout` date
);

-- --------------------------------------------------------

--
-- Table structure for table `messages`
--

CREATE TABLE `messages` (
  `MESSAGE_ID` bigint(20) UNSIGNED NOT NULL,
  `GUEST_ID` bigint(20) UNSIGNED NOT NULL,
  `STAFF_ID` bigint(20) UNSIGNED DEFAULT NULL,
  `Message_Text` text NOT NULL,
  `Admin_Reply` text DEFAULT NULL,
  `Status` varchar(50) NOT NULL DEFAULT 'Unread',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `messages`
--

INSERT INTO `messages` (`MESSAGE_ID`, `GUEST_ID`, `STAFF_ID`, `Message_Text`, `Admin_Reply`, `Status`, `created_at`, `updated_at`) VALUES
(1, 2, NULL, 'ffdsf', NULL, 'Unread', '2026-05-10 10:14:34', '2026-05-10 10:14:34'),
(2, 2, NULL, 'ow hi', NULL, 'Sent', '2026-05-10 10:14:43', '2026-05-10 10:14:43'),
(3, 2, NULL, 'hi', NULL, 'Sent', '2026-05-10 10:14:50', '2026-05-10 10:14:50'),
(4, 2, 2, 'hi', NULL, 'Sent', '2026-05-10 10:15:18', '2026-05-10 10:15:18'),
(5, 2, 2, 'hi', NULL, 'Sent', '2026-05-10 10:17:23', '2026-05-10 10:17:23'),
(6, 2, 2, 'hi zan i love uu', NULL, 'Sent', '2026-05-10 10:17:39', '2026-05-10 10:17:39'),
(7, 2, NULL, 'ewre', NULL, 'Unread', '2026-05-12 08:01:57', '2026-05-12 08:01:57'),
(8, 2, NULL, 'gfgd', NULL, 'Unread', '2026-05-13 00:52:35', '2026-05-13 00:52:35'),
(9, 2, 2, 'bjb', NULL, 'Sent', '2026-05-13 08:42:22', '2026-05-13 08:42:22'),
(10, 1, NULL, 'hhvhk', NULL, 'Unread', '2026-05-13 08:42:30', '2026-05-13 08:42:30'),
(11, 1, 2, 'bvhjfuyfy', NULL, 'Sent', '2026-05-13 08:42:39', '2026-05-13 08:42:39'),
(12, 1, 2, 'bgvyuyb', NULL, 'Sent', '2026-05-14 00:16:36', '2026-05-14 00:16:36'),
(13, 2, 2, 'hi', NULL, 'Sent', '2026-05-20 22:55:09', '2026-05-20 22:55:09'),
(14, 2, 2, 'not me', NULL, 'Sent', '2026-05-20 22:55:15', '2026-05-20 22:55:15'),
(15, 2, NULL, 'gdghsfg', NULL, 'Unread', '2026-05-20 23:04:24', '2026-05-20 23:04:24'),
(16, 2, NULL, 'df', NULL, 'Unread', '2026-05-20 23:04:24', '2026-05-20 23:04:24'),
(17, 2, NULL, 'df', NULL, 'Unread', '2026-05-20 23:04:24', '2026-05-20 23:04:24'),
(18, 2, NULL, 'd', NULL, 'Unread', '2026-05-20 23:04:24', '2026-05-20 23:04:24'),
(19, 2, NULL, 'f', NULL, 'Unread', '2026-05-20 23:04:25', '2026-05-20 23:04:25'),
(20, 2, NULL, 'ds', NULL, 'Unread', '2026-05-20 23:04:25', '2026-05-20 23:04:25'),
(21, 2, NULL, 'f', NULL, 'Unread', '2026-05-20 23:04:25', '2026-05-20 23:04:25'),
(22, 2, NULL, 'gfkdjgdfdfg', NULL, 'Unread', '2026-05-20 23:04:25', '2026-05-20 23:04:25'),
(23, 2, NULL, 'fd', NULL, 'Unread', '2026-05-20 23:04:26', '2026-05-20 23:04:26'),
(24, 2, NULL, 'g', NULL, 'Unread', '2026-05-20 23:04:26', '2026-05-20 23:04:26'),
(25, 2, NULL, 'gf', NULL, 'Unread', '2026-05-20 23:04:26', '2026-05-20 23:04:26'),
(26, 2, NULL, 'g', NULL, 'Unread', '2026-05-20 23:04:26', '2026-05-20 23:04:26'),
(27, 2, NULL, 'df', NULL, 'Unread', '2026-05-20 23:04:26', '2026-05-20 23:04:26'),
(28, 2, NULL, 'g', NULL, 'Unread', '2026-05-20 23:04:27', '2026-05-20 23:04:27');

-- --------------------------------------------------------

--
-- Table structure for table `migrations`
--

CREATE TABLE `migrations` (
  `id` int(10) UNSIGNED NOT NULL,
  `migration` varchar(255) NOT NULL,
  `batch` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `migrations`
--

INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES
(1, '2026_04_25_070448_create_services_table', 1),
(2, '2026_04_25_070448_create_staff_table', 1),
(3, '2026_04_25_070449_create_guest_table', 1),
(4, '2026_04_25_070449_create_room_table', 1),
(5, '2026_04_25_070450_create_reservation_table', 1),
(6, '2026_04_25_070451_create_payment_table', 1),
(7, '2026_04_25_070952_create_reservation_services_table', 1),
(8, '2026_04_28_075228_create_messages_table', 1),
(9, '2026_05_13_085141_create_sessions_table', 2);

-- --------------------------------------------------------

--
-- Stand-in structure for view `monthly_revenue_view`
-- (See below for the actual view)
--
CREATE TABLE `monthly_revenue_view` (
`Year` int(4)
,`Month` int(2)
,`Month_Name` varchar(9)
,`Total_Bookings` bigint(21)
,`Total_Revenue` decimal(32,2)
,`Avg_Revenue_Per_Booking` decimal(14,6)
,`Unique_Guests` bigint(21)
);

-- --------------------------------------------------------

--
-- Stand-in structure for view `occupied_rooms_view`
-- (See below for the actual view)
--
CREATE TABLE `occupied_rooms_view` (
`ROOM_ID` bigint(20) unsigned
,`Room_Number` varchar(10)
,`Room_Type` varchar(50)
,`Guest_Name` varchar(201)
,`Phone_Number` varchar(20)
,`Check_In_Date` date
,`Check_Out_Date` date
,`Nights_Remaining` int(7)
,`RESERVATION_ID` bigint(20) unsigned
,`Total_Amount` decimal(10,2)
);

-- --------------------------------------------------------

--
-- Table structure for table `payment`
--

CREATE TABLE `payment` (
  `PAYMENT_ID` bigint(20) UNSIGNED NOT NULL,
  `RESERVATION_ID` bigint(20) UNSIGNED NOT NULL,
  `STAFF_ID` bigint(20) UNSIGNED DEFAULT NULL,
  `Amount` decimal(10,2) NOT NULL,
  `Payment_Date` datetime NOT NULL DEFAULT current_timestamp(),
  `Payment_Method` varchar(50) DEFAULT NULL,
  `Receipt_Image` varchar(255) DEFAULT NULL,
  `Payment_Status` varchar(50) DEFAULT '50% Deposit',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `payment`
--

INSERT INTO `payment` (`PAYMENT_ID`, `RESERVATION_ID`, `STAFF_ID`, `Amount`, `Payment_Date`, `Payment_Method`, `Receipt_Image`, `Payment_Status`, `created_at`, `updated_at`) VALUES
(3, 3, NULL, 73360.00, '2026-05-06 17:55:59', 'E-Money', NULL, '50% Deposit', NULL, NULL),
(4, 4, NULL, 44800.00, '2026-05-06 18:08:01', 'E-Money', NULL, '50% Deposit', NULL, NULL),
(5, 5, NULL, 576.80, '2026-05-06 19:37:21', 'E-Money', NULL, '50% Deposit', NULL, NULL),
(6, 6, NULL, 85471.68, '2026-05-07 04:37:34', 'E-Money', NULL, '50% Deposit', NULL, NULL),
(7, 7, NULL, 22960.00, '2026-05-07 08:27:01', 'E-Money', NULL, 'Fully Paid', NULL, '2026-05-10 02:17:30'),
(8, 8, NULL, 256.00, '2026-05-10 09:02:53', 'E-Money', NULL, 'Fully Paid', NULL, '2026-05-10 02:17:26'),
(9, 9, NULL, 7750.00, '2026-05-10 09:08:40', 'E-Money', NULL, 'Fully Paid', NULL, '2026-05-10 02:17:23'),
(10, 10, NULL, 45.00, '2026-05-10 09:16:42', 'E-Money', NULL, 'Fully Paid', NULL, '2026-05-10 02:22:29'),
(11, 11, NULL, 20000.00, '2026-05-10 09:18:53', 'E-Money', NULL, 'Fully Paid', NULL, '2026-05-10 02:17:19'),
(12, 12, NULL, 9.00, '2026-05-10 09:21:55', 'E-Money', NULL, 'Fully Paid', NULL, '2026-05-10 02:17:16'),
(13, 13, NULL, 45000.00, '2026-05-10 09:42:32', 'E-Money', '/images/receipts/1778406152_WIN_20260415_22_37_03_Pro.jpg', 'Fully Paid', NULL, '2026-05-10 02:17:13'),
(14, 11, 2, 20000.00, '2026-05-10 10:13:24', 'E-Money', NULL, 'Fully Paid', '2026-05-10 02:13:24', '2026-05-10 02:17:19'),
(15, 9, 3, 7750.00, '2026-05-10 10:14:10', 'E-Money', NULL, 'Fully Paid', '2026-05-10 02:14:10', '2026-05-10 02:17:23'),
(16, 10, 3, 45.00, '2026-05-10 10:22:29', 'E-Money', NULL, 'Fully Paid', '2026-05-10 02:22:29', '2026-05-10 02:22:29'),
(17, 14, NULL, 7500.00, '2026-05-10 17:21:04', 'E-Money', '/images/receipts/1778433664_WIN_20260415_22_37_03_Pro.jpg', '50% Deposit', NULL, NULL),
(18, 15, NULL, 251.00, '2026-05-12 16:11:09', 'E-Money', '/images/receipts/1778602269_WIN_20260415_22_37_03_Pro.jpg', '50% Deposit', NULL, NULL),
(19, 16, NULL, 40000.00, '2026-05-13 08:20:14', 'E-Money', '/images/receipts/1778660412_WIN_20260415_22_37_03_Pro.jpg', 'Fully Paid', NULL, '2026-05-14 00:20:52'),
(20, 17, NULL, 277.00, '2026-05-13 16:11:48', 'E-Money', '/storage/receipts/1778688708_Screenshot_2026-03-17_232733.png', '50% Deposit', NULL, NULL),
(21, 18, NULL, 45750.00, '2026-05-13 19:33:24', 'E-Money', '/storage/receipts/1778700804_Screenshot_2026-03-17_233858.png', 'Fully Paid', NULL, '2026-05-13 19:28:13'),
(22, 18, 3, 45750.00, '2026-05-14 03:28:13', 'E-Money', NULL, 'Fully Paid', '2026-05-13 19:28:13', '2026-05-13 19:28:13'),
(23, 19, NULL, 7500.00, '2026-05-14 08:14:52', 'E-Money', '/storage/receipts/1778746492_Screenshot_2026-03-17_232733.png', '50% Deposit', NULL, NULL),
(24, 16, 3, 40000.00, '2026-05-14 08:20:52', 'E-Money', NULL, 'Fully Paid', '2026-05-14 00:20:52', '2026-05-14 00:20:52'),
(25, 20, NULL, 20250.00, '2026-05-21 07:03:54', 'E-Money', '/images/receipts/1779347034_receipt.jpg', 'Fully Paid', NULL, '2026-05-20 23:04:39'),
(26, 20, 2, 20250.00, '2026-05-21 07:04:11', 'E-Money', NULL, 'Fully Paid', '2026-05-20 23:04:11', '2026-05-20 23:04:39'),
(27, 21, NULL, 178.50, '2026-05-21 09:42:23', 'E-Money', '/images/receipts/1779356543_receipt.jpg', 'Fully Paid', NULL, '2026-05-21 01:43:03'),
(28, 21, 2, 178.50, '2026-05-21 09:43:03', 'E-Money', NULL, 'Fully Paid', '2026-05-21 01:43:03', '2026-05-21 01:43:03');

--
-- Triggers `payment`
--
DELIMITER $$
CREATE TRIGGER `trg_after_payment_insert` BEFORE INSERT ON `payment` FOR EACH ROW BEGIN
    IF NEW.Payment_Status IS NULL OR NEW.Payment_Status = '' THEN
        SET NEW.Payment_Status = '50% Deposit';
    END IF;
    IF NEW.Payment_Date IS NULL THEN
        SET NEW.Payment_Date = NOW();
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Stand-in structure for view `pending_reservations_view`
-- (See below for the actual view)
--
CREATE TABLE `pending_reservations_view` (
`RESERVATION_ID` bigint(20) unsigned
,`Guest_Name` varchar(201)
,`Email` varchar(150)
,`Phone_Number` varchar(20)
,`Room_Number` varchar(10)
,`Room_Type` varchar(50)
,`Check_In_Date` date
,`Check_Out_Date` date
,`Total_Amount` decimal(10,2)
,`Payment_Method` varchar(50)
,`Receipt_Image` varchar(255)
,`Submitted_At` timestamp
,`Days_Waiting` int(7)
);

-- --------------------------------------------------------

--
-- Table structure for table `reservation`
--

CREATE TABLE `reservation` (
  `RESERVATION_ID` bigint(20) UNSIGNED NOT NULL,
  `GUEST_ID` bigint(20) UNSIGNED NOT NULL,
  `ROOM_ID` bigint(20) UNSIGNED NOT NULL,
  `STAFF_ID` bigint(20) UNSIGNED DEFAULT NULL,
  `Number_of_Guests` int(11) DEFAULT NULL,
  `Check_In_Date` date NOT NULL,
  `Check_Out_Date` date NOT NULL,
  `Total_Amount` decimal(10,2) DEFAULT NULL,
  `Status` varchar(50) NOT NULL DEFAULT 'Pending',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `reservation`
--

INSERT INTO `reservation` (`RESERVATION_ID`, `GUEST_ID`, `ROOM_ID`, `STAFF_ID`, `Number_of_Guests`, `Check_In_Date`, `Check_Out_Date`, `Total_Amount`, `Status`, `created_at`, `updated_at`) VALUES
(3, 2, 8, 2, NULL, '2026-05-07', '2026-05-20', 73360.00, 'Checked Out', NULL, NULL),
(4, 2, 8, 3, NULL, '2026-05-07', '2026-05-15', 44800.00, 'Checked Out', NULL, NULL),
(5, 2, 9, 3, NULL, '2026-05-07', '2026-05-22', 576.80, 'Checked Out', NULL, NULL),
(6, 2, 7, NULL, NULL, '2026-05-07', '2026-05-21', 85471.68, 'Pending', NULL, NULL),
(7, 2, 8, 2, NULL, '2026-05-29', '2026-06-02', 22960.00, 'Checked Out', NULL, NULL),
(8, 2, 9, 2, NULL, '2026-05-10', '2026-05-22', 256.00, 'Checked Out', NULL, NULL),
(9, 2, 10, 3, NULL, '2026-05-10', '2026-05-13', 7750.00, 'Checked Out', NULL, NULL),
(10, 2, 13, 3, NULL, '2026-05-10', '2026-05-28', 45.00, 'Confirmed', NULL, NULL),
(11, 2, 12, 2, NULL, '2026-05-10', '2026-05-14', 20000.00, 'Checked Out', NULL, NULL),
(12, 2, 14, 2, NULL, '2026-05-10', '2026-05-13', 9.00, 'Checked Out', NULL, NULL),
(13, 2, 11, 2, NULL, '2026-05-10', '2026-05-28', 45000.00, 'Checked Out', NULL, NULL),
(14, 2, 8, 2, NULL, '2026-05-11', '2026-05-14', 7500.00, 'Confirmed', NULL, NULL),
(15, 2, 9, NULL, NULL, '2026-05-13', '2026-05-15', 251.00, 'Pending', NULL, NULL),
(16, 2, 10, 3, NULL, '2026-05-13', '2026-05-29', 40000.00, 'Confirmed', NULL, NULL),
(17, 1, 14, 2, NULL, '2026-05-14', '2026-05-23', 277.00, 'Confirmed', NULL, NULL),
(18, 1, 12, 3, NULL, '2026-05-14', '2026-05-23', 45750.00, 'Confirmed', NULL, NULL),
(19, 1, 11, NULL, NULL, '2026-05-16', '2026-05-19', 7500.00, 'Pending', NULL, NULL),
(20, 2, 8, 2, NULL, '2026-05-21', '2026-05-29', 20250.00, 'Checked Out', NULL, NULL),
(21, 2, 9, 2, NULL, '2026-05-21', '2026-05-28', 178.50, 'Confirmed', NULL, NULL);

--
-- Triggers `reservation`
--
DELIMITER $$
CREATE TRIGGER `trg_after_reservation_confirmed` AFTER UPDATE ON `reservation` FOR EACH ROW BEGIN
    -- When reservation is confirmed or booked → lock the room
    IF NEW.Status IN ('Confirmed', 'Booked') AND OLD.Status NOT IN ('Confirmed', 'Booked') THEN
        UPDATE room
        SET Status = 'Booked', updated_at = NOW()
        WHERE ROOM_ID = NEW.ROOM_ID;
    END IF;

    -- When reservation is cancelled → free the room
    IF NEW.Status = 'Cancelled' AND OLD.Status != 'Cancelled' THEN
        UPDATE room
        SET Status = 'Available', updated_at = NOW()
        WHERE ROOM_ID = NEW.ROOM_ID;
    END IF;

    -- When reservation is checked out → mark room as Needs Cleaning
    IF NEW.Status = 'Checked Out' AND OLD.Status != 'Checked Out' THEN
        UPDATE room
        SET Status = 'Available',
            cleaning_status = 'Needs Cleaning',
            updated_at = NOW()
        WHERE ROOM_ID = NEW.ROOM_ID;
    END IF;
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_prevent_double_booking` BEFORE INSERT ON `reservation` FOR EACH ROW BEGIN
    DECLARE conflict_count INT;

    SELECT COUNT(*) INTO conflict_count
    FROM reservation
    WHERE ROOM_ID = NEW.ROOM_ID
      AND Status IN ('Pending', 'Confirmed', 'Booked')
      AND Check_In_Date  < NEW.Check_Out_Date
      AND Check_Out_Date > NEW.Check_In_Date;

    IF conflict_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Room is already booked for the selected dates.';
    END IF;
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Table structure for table `reservation_services`
--

CREATE TABLE `reservation_services` (
  `RESERVATION_ID` bigint(20) UNSIGNED NOT NULL,
  `SERVICES_ID` bigint(20) UNSIGNED NOT NULL,
  `Quantity` int(11) DEFAULT 1,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `reservation_services`
--

INSERT INTO `reservation_services` (`RESERVATION_ID`, `SERVICES_ID`, `Quantity`, `created_at`, `updated_at`) VALUES
(3, 1, 1, '2026-05-06 09:55:59', '2026-05-06 09:55:59'),
(5, 1, 1, '2026-05-06 11:37:21', '2026-05-06 11:37:21'),
(7, 1, 1, '2026-05-07 00:27:01', '2026-05-07 00:27:01'),
(8, 1, 1, '2026-05-10 01:02:53', '2026-05-10 01:02:53'),
(9, 1, 1, '2026-05-10 01:08:40', '2026-05-10 01:08:40'),
(15, 1, 1, '2026-05-12 08:11:09', '2026-05-12 08:11:09'),
(17, 1, 1, '2026-05-13 08:11:48', '2026-05-13 08:11:48'),
(18, 2, 1, '2026-05-13 11:33:24', '2026-05-13 11:33:24'),
(20, 1, 1, '2026-05-20 23:03:54', '2026-05-20 23:03:54'),
(21, 3, 1, '2026-05-21 01:42:23', '2026-05-21 01:42:23');

-- --------------------------------------------------------

--
-- Table structure for table `room`
--

CREATE TABLE `room` (
  `ROOM_ID` bigint(20) UNSIGNED NOT NULL,
  `Room_Number` varchar(10) NOT NULL,
  `Room_Type` varchar(50) NOT NULL,
  `Capacity` int(11) NOT NULL,
  `Price_Per_Night` decimal(10,2) NOT NULL,
  `Details` text DEFAULT NULL,
  `Inclusions` text DEFAULT NULL,
  `Picture_Url` varchar(255) DEFAULT NULL,
  `Status` varchar(50) NOT NULL,
  `Floor_Number` int(11) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `cleaning_status` varchar(50) NOT NULL DEFAULT 'Clean'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `room`
--

INSERT INTO `room` (`ROOM_ID`, `Room_Number`, `Room_Type`, `Capacity`, `Price_Per_Night`, `Details`, `Inclusions`, `Picture_Url`, `Status`, `Floor_Number`, `created_at`, `updated_at`, `cleaning_status`) VALUES
(7, '101', 'Executive Suite', 4, 5451.00, '454', NULL, '/images/rooms/1779346723_download_(8).jpg', 'Available', NULL, '2026-05-06 02:38:13', '2026-05-20 22:58:43', 'Needs Cleaning'),
(8, '102', 'Executive Suite', 5, 5000.00, 'sda', NULL, '/images/rooms/1778069613_download_(6).jpg', 'Available', NULL, '2026-05-06 04:13:33', '2026-05-20 23:04:43', 'Available'),
(9, '103', 'Executive Suite', 4, 1.00, 'cxcz', NULL, '/images/rooms/1778069633_download_(6).jpg', 'Booked', NULL, '2026-05-06 04:13:53', '2026-05-21 09:42:37', 'Needs Cleaning'),
(10, '104', 'Family Suite', 5, 5000.00, 'fg', NULL, '/images/rooms/1778069657_download_(6).jpg', 'Available', NULL, '2026-05-06 04:14:17', '2026-05-20 22:52:37', 'Needs Cleaning'),
(11, '105', 'Deluxe Room', 5, 5000.00, 'fdfs', NULL, '/images/rooms/1778069682_download_(6).jpg', 'Available', NULL, '2026-05-06 04:14:42', '2026-05-20 22:52:41', 'Available'),
(12, '106', 'Family Suite', 5, 10000.00, 'cd', NULL, '/images/rooms/1778069711_download_(6).jpg', 'Available', NULL, '2026-05-06 04:15:12', '2026-05-20 22:52:42', 'Needs Cleaning'),
(13, '107', 'Executive Suite', 5, 5.00, 'dsf', NULL, '/images/rooms/1778069735_download_(6).jpg', 'Available', NULL, '2026-05-06 04:15:35', '2026-05-20 22:52:39', 'Needs Cleaning'),
(14, '108', 'Executive Suite', 1, 6.00, 'dad', NULL, '/images/rooms/1778069763_download_(6).jpg', 'Available', NULL, '2026-05-06 04:16:03', '2026-05-20 22:52:38', 'Needs Cleaning'),
(15, '109', 'Executive Suite', 5, 232.00, 'cddg', NULL, '/images/rooms/1778069782_download_(6).jpg', 'Available', NULL, '2026-05-06 04:16:22', '2026-05-06 04:16:22', 'Clean'),
(16, '443', 'Deluxe Room', 10, 7000.00, 'big room', NULL, '/images/rooms/1779346778_Hotel_Nikko_San_Francisco_— Hotel_Review___Condé_Nast_Traveler.jpg', 'Available', NULL, '2026-05-20 22:59:38', '2026-05-20 22:59:38', 'Clean'),
(17, '777', 'Deluxe Room', 15, 8000.00, 'very big room', NULL, '/images/rooms/1779347279_download_(8).jpg', 'Available', NULL, '2026-05-20 23:06:30', '2026-05-20 23:07:59', 'Clean'),
(18, '223', 'Family Suite', 6, 3500.00, 'ncfor family', NULL, '/images/rooms/1779347375_Hotel_Nikko_San_Francisco_— Hotel_Review___Condé_Nast_Traveler.jpg', 'Available', NULL, '2026-05-20 23:09:35', '2026-05-20 23:09:35', 'Clean');

-- --------------------------------------------------------

--
-- Table structure for table `services`
--

CREATE TABLE `services` (
  `SERVICES_ID` bigint(20) UNSIGNED NOT NULL,
  `Service_Name` varchar(100) NOT NULL,
  `Price` decimal(10,2) NOT NULL,
  `Description` text DEFAULT NULL,
  `Service_Category` varchar(50) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `services`
--

INSERT INTO `services` (`SERVICES_ID`, `Service_Name`, `Price`, `Description`, `Service_Category`, `created_at`, `updated_at`) VALUES
(1, 'Buffet, Every Morning', 500.00, NULL, 'Dining', '2026-05-05 08:25:06', '2026-05-05 08:25:06'),
(2, 'Airport Shuttle', 1500.00, NULL, 'Transport', '2026-05-12 08:16:31', '2026-05-12 08:16:31'),
(3, 'Foot Spa', 350.00, NULL, 'Wellness', '2026-05-20 23:05:00', '2026-05-20 23:05:00');

-- --------------------------------------------------------

--
-- Table structure for table `sessions`
--

CREATE TABLE `sessions` (
  `id` varchar(255) NOT NULL,
  `user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` text DEFAULT NULL,
  `payload` longtext NOT NULL,
  `last_activity` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `sessions`
--

INSERT INTO `sessions` (`id`, `user_id`, `ip_address`, `user_agent`, `payload`, `last_activity`) VALUES
('nofvNE7fvxOTzhrgXlWKOfteBm6nyZ0lRDVqdrsu', NULL, '127.0.0.1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/148.0.0.0 Safari/537.36', 'eyJfdG9rZW4iOiJNVDRabEVGQTVtZTRVTUhzbUY2ZTlGdkZFODVPU1JKT2UyWjRyaHpWIiwiX3ByZXZpb3VzIjp7InVybCI6Imh0dHA6XC9cLzEyNy4wLjAuMTo4MDAwXC9nZXQtbWVzc2FnZXMiLCJyb3V0ZSI6bnVsbH0sIl9mbGFzaCI6eyJvbGQiOltdLCJuZXciOltdfSwiZ3Vlc3RfaWQiOjJ9', 1778671005);

-- --------------------------------------------------------

--
-- Table structure for table `staff`
--

CREATE TABLE `staff` (
  `STAFF_ID` bigint(20) UNSIGNED NOT NULL,
  `First_Name` varchar(100) NOT NULL,
  `Last_Name` varchar(100) NOT NULL,
  `Email` varchar(150) NOT NULL,
  `Phone` varchar(20) DEFAULT NULL,
  `Address` varchar(255) DEFAULT NULL,
  `Password` varchar(255) NOT NULL,
  `Role` varchar(50) DEFAULT NULL,
  `Status` varchar(50) NOT NULL DEFAULT 'Active',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `staff`
--

INSERT INTO `staff` (`STAFF_ID`, `First_Name`, `Last_Name`, `Email`, `Phone`, `Address`, `Password`, `Role`, `Status`, `created_at`, `updated_at`) VALUES
(1, 'Mary', 'Tabilangan', 'orish@gmail.com', NULL, NULL, '$2y$12$.I/n/5/w6Nu9qF3WX/ISqe7GvHRE9TkW0Mx8D52TckCK3j0Bzeiwi', 'Staff', 'Active', '2026-05-05 00:11:52', '2026-05-05 00:11:52'),
(2, 'Russel', 'Ragadio', 'admin@gmail.com', NULL, NULL, '$2y$12$9b9Hy1nVTXalf.xKDQnfWOFaFB/T/gyPB634srCEaYbIgWdo4r.X.', 'Admin', 'Active', '2026-05-05 00:35:27', '2026-05-05 00:35:27'),
(3, 'RUSSEL', 'RAGADIO', 'staff@gmail.com', NULL, NULL, '$2y$12$86u/oOSw59EMYByZSPqqyeGKzGcJktlRqap1lxjmZsoFlt3M6gXfC', 'Staff', 'Active', '2026-05-05 00:50:22', '2026-05-05 00:50:22');

-- --------------------------------------------------------

--
-- Structure for view `available_rooms_view`
--
DROP TABLE IF EXISTS `available_rooms_view`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `available_rooms_view`  AS SELECT `r`.`ROOM_ID` AS `ROOM_ID`, `r`.`Room_Number` AS `Room_Number`, `r`.`Room_Type` AS `Room_Type`, `r`.`Price_Per_Night` AS `Price_Per_Night`, `r`.`Capacity` AS `Capacity`, `r`.`Picture_Url` AS `Picture_Url`, `r`.`cleaning_status` AS `cleaning_status` FROM `room` AS `r` WHERE `r`.`Status` = 'Available' ;

-- --------------------------------------------------------

--
-- Structure for view `guest_reservations_view`
--
DROP TABLE IF EXISTS `guest_reservations_view`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `guest_reservations_view`  AS SELECT `res`.`RESERVATION_ID` AS `RESERVATION_ID`, `res`.`Status` AS `Reservation_Status`, `res`.`Check_In_Date` AS `Check_In_Date`, `res`.`Check_Out_Date` AS `Check_Out_Date`, `res`.`Total_Amount` AS `Total_Amount`, to_days(`res`.`Check_Out_Date`) - to_days(`res`.`Check_In_Date`) AS `Nights`, `g`.`GUEST_ID` AS `GUEST_ID`, concat(`g`.`First_Name`,' ',`g`.`Last_Name`) AS `Guest_Name`, `g`.`Email` AS `Guest_Email`, `g`.`Phone_Number` AS `Guest_Phone`, `r`.`ROOM_ID` AS `ROOM_ID`, `r`.`Room_Number` AS `Room_Number`, `r`.`Room_Type` AS `Room_Type`, `r`.`Price_Per_Night` AS `Price_Per_Night`, `p`.`Payment_Status` AS `Payment_Status`, `p`.`Payment_Method` AS `Payment_Method`, `p`.`Amount` AS `Amount_Paid`, concat(`s`.`First_Name`,' ',`s`.`Last_Name`) AS `Confirmed_By` FROM ((((`reservation` `res` join `guest` `g` on(`res`.`GUEST_ID` = `g`.`GUEST_ID`)) join `room` `r` on(`res`.`ROOM_ID` = `r`.`ROOM_ID`)) left join `payment` `p` on(`p`.`RESERVATION_ID` = `res`.`RESERVATION_ID`)) left join `staff` `s` on(`res`.`STAFF_ID` = `s`.`STAFF_ID`)) ;

-- --------------------------------------------------------

--
-- Structure for view `housekeeping_view`
--
DROP TABLE IF EXISTS `housekeeping_view`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `housekeeping_view`  AS SELECT `r`.`ROOM_ID` AS `ROOM_ID`, `r`.`Room_Number` AS `Room_Number`, `r`.`Room_Type` AS `Room_Type`, `r`.`cleaning_status` AS `cleaning_status`, `r`.`Status` AS `Room_Status`, max(`res`.`Check_Out_Date`) AS `Last_Checkout` FROM (`room` `r` left join `reservation` `res` on(`res`.`ROOM_ID` = `r`.`ROOM_ID` and `res`.`Status` = 'Checked Out')) WHERE `r`.`cleaning_status` = 'Needs Cleaning' GROUP BY `r`.`ROOM_ID`, `r`.`Room_Number`, `r`.`Room_Type`, `r`.`cleaning_status`, `r`.`Status` ;

-- --------------------------------------------------------

--
-- Structure for view `monthly_revenue_view`
--
DROP TABLE IF EXISTS `monthly_revenue_view`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `monthly_revenue_view`  AS SELECT year(`p`.`Payment_Date`) AS `Year`, month(`p`.`Payment_Date`) AS `Month`, monthname(`p`.`Payment_Date`) AS `Month_Name`, count(distinct `res`.`RESERVATION_ID`) AS `Total_Bookings`, sum(`p`.`Amount`) AS `Total_Revenue`, avg(`p`.`Amount`) AS `Avg_Revenue_Per_Booking`, count(distinct `res`.`GUEST_ID`) AS `Unique_Guests` FROM (`payment` `p` join `reservation` `res` on(`p`.`RESERVATION_ID` = `res`.`RESERVATION_ID`)) WHERE `res`.`Status` in ('Confirmed','Booked','Checked Out') GROUP BY year(`p`.`Payment_Date`), month(`p`.`Payment_Date`), monthname(`p`.`Payment_Date`) ORDER BY year(`p`.`Payment_Date`) DESC, month(`p`.`Payment_Date`) DESC ;

-- --------------------------------------------------------

--
-- Structure for view `occupied_rooms_view`
--
DROP TABLE IF EXISTS `occupied_rooms_view`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `occupied_rooms_view`  AS SELECT `r`.`ROOM_ID` AS `ROOM_ID`, `r`.`Room_Number` AS `Room_Number`, `r`.`Room_Type` AS `Room_Type`, concat(`g`.`First_Name`,' ',`g`.`Last_Name`) AS `Guest_Name`, `g`.`Phone_Number` AS `Phone_Number`, `res`.`Check_In_Date` AS `Check_In_Date`, `res`.`Check_Out_Date` AS `Check_Out_Date`, to_days(`res`.`Check_Out_Date`) - to_days(curdate()) AS `Nights_Remaining`, `res`.`RESERVATION_ID` AS `RESERVATION_ID`, `res`.`Total_Amount` AS `Total_Amount` FROM ((`room` `r` join `reservation` `res` on(`res`.`ROOM_ID` = `r`.`ROOM_ID`)) join `guest` `g` on(`res`.`GUEST_ID` = `g`.`GUEST_ID`)) WHERE `res`.`Status` in ('Confirmed','Booked') AND `res`.`Check_In_Date` <= curdate() AND `res`.`Check_Out_Date` > curdate() ;

-- --------------------------------------------------------

--
-- Structure for view `pending_reservations_view`
--
DROP TABLE IF EXISTS `pending_reservations_view`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `pending_reservations_view`  AS SELECT `res`.`RESERVATION_ID` AS `RESERVATION_ID`, concat(`g`.`First_Name`,' ',`g`.`Last_Name`) AS `Guest_Name`, `g`.`Email` AS `Email`, `g`.`Phone_Number` AS `Phone_Number`, `r`.`Room_Number` AS `Room_Number`, `r`.`Room_Type` AS `Room_Type`, `res`.`Check_In_Date` AS `Check_In_Date`, `res`.`Check_Out_Date` AS `Check_Out_Date`, `res`.`Total_Amount` AS `Total_Amount`, `p`.`Payment_Method` AS `Payment_Method`, `p`.`Receipt_Image` AS `Receipt_Image`, `res`.`created_at` AS `Submitted_At`, to_days(curdate()) - to_days(cast(`res`.`created_at` as date)) AS `Days_Waiting` FROM (((`reservation` `res` join `guest` `g` on(`res`.`GUEST_ID` = `g`.`GUEST_ID`)) join `room` `r` on(`res`.`ROOM_ID` = `r`.`ROOM_ID`)) left join `payment` `p` on(`p`.`RESERVATION_ID` = `res`.`RESERVATION_ID`)) WHERE `res`.`Status` = 'Pending' ORDER BY `res`.`created_at` ASC ;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `guest`
--
ALTER TABLE `guest`
  ADD PRIMARY KEY (`GUEST_ID`),
  ADD UNIQUE KEY `guest_email_unique` (`Email`);

--
-- Indexes for table `messages`
--
ALTER TABLE `messages`
  ADD PRIMARY KEY (`MESSAGE_ID`),
  ADD KEY `messages_guest_id_foreign` (`GUEST_ID`),
  ADD KEY `messages_staff_id_foreign` (`STAFF_ID`);

--
-- Indexes for table `migrations`
--
ALTER TABLE `migrations`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `payment`
--
ALTER TABLE `payment`
  ADD PRIMARY KEY (`PAYMENT_ID`),
  ADD KEY `payment_reservation_id_foreign` (`RESERVATION_ID`),
  ADD KEY `payment_staff_id_foreign` (`STAFF_ID`);

--
-- Indexes for table `reservation`
--
ALTER TABLE `reservation`
  ADD PRIMARY KEY (`RESERVATION_ID`),
  ADD KEY `reservation_guest_id_foreign` (`GUEST_ID`),
  ADD KEY `reservation_room_id_foreign` (`ROOM_ID`),
  ADD KEY `reservation_staff_id_foreign` (`STAFF_ID`);

--
-- Indexes for table `reservation_services`
--
ALTER TABLE `reservation_services`
  ADD KEY `reservation_services_reservation_id_foreign` (`RESERVATION_ID`),
  ADD KEY `reservation_services_services_id_foreign` (`SERVICES_ID`);

--
-- Indexes for table `room`
--
ALTER TABLE `room`
  ADD PRIMARY KEY (`ROOM_ID`);

--
-- Indexes for table `services`
--
ALTER TABLE `services`
  ADD PRIMARY KEY (`SERVICES_ID`);

--
-- Indexes for table `sessions`
--
ALTER TABLE `sessions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `sessions_user_id_index` (`user_id`),
  ADD KEY `sessions_last_activity_index` (`last_activity`);

--
-- Indexes for table `staff`
--
ALTER TABLE `staff`
  ADD PRIMARY KEY (`STAFF_ID`),
  ADD UNIQUE KEY `staff_email_unique` (`Email`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `guest`
--
ALTER TABLE `guest`
  MODIFY `GUEST_ID` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT for table `messages`
--
ALTER TABLE `messages`
  MODIFY `MESSAGE_ID` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=29;

--
-- AUTO_INCREMENT for table `migrations`
--
ALTER TABLE `migrations`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=10;

--
-- AUTO_INCREMENT for table `payment`
--
ALTER TABLE `payment`
  MODIFY `PAYMENT_ID` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=29;

--
-- AUTO_INCREMENT for table `reservation`
--
ALTER TABLE `reservation`
  MODIFY `RESERVATION_ID` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=22;

--
-- AUTO_INCREMENT for table `room`
--
ALTER TABLE `room`
  MODIFY `ROOM_ID` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=19;

--
-- AUTO_INCREMENT for table `services`
--
ALTER TABLE `services`
  MODIFY `SERVICES_ID` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `staff`
--
ALTER TABLE `staff`
  MODIFY `STAFF_ID` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `messages`
--
ALTER TABLE `messages`
  ADD CONSTRAINT `messages_guest_id_foreign` FOREIGN KEY (`GUEST_ID`) REFERENCES `guest` (`GUEST_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `messages_staff_id_foreign` FOREIGN KEY (`STAFF_ID`) REFERENCES `staff` (`STAFF_ID`) ON DELETE CASCADE;

--
-- Constraints for table `payment`
--
ALTER TABLE `payment`
  ADD CONSTRAINT `payment_reservation_id_foreign` FOREIGN KEY (`RESERVATION_ID`) REFERENCES `reservation` (`RESERVATION_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `payment_staff_id_foreign` FOREIGN KEY (`STAFF_ID`) REFERENCES `staff` (`STAFF_ID`) ON DELETE SET NULL;

--
-- Constraints for table `reservation`
--
ALTER TABLE `reservation`
  ADD CONSTRAINT `reservation_guest_id_foreign` FOREIGN KEY (`GUEST_ID`) REFERENCES `guest` (`GUEST_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `reservation_room_id_foreign` FOREIGN KEY (`ROOM_ID`) REFERENCES `room` (`ROOM_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `reservation_staff_id_foreign` FOREIGN KEY (`STAFF_ID`) REFERENCES `staff` (`STAFF_ID`) ON DELETE SET NULL;

--
-- Constraints for table `reservation_services`
--
ALTER TABLE `reservation_services`
  ADD CONSTRAINT `reservation_services_reservation_id_foreign` FOREIGN KEY (`RESERVATION_ID`) REFERENCES `reservation` (`RESERVATION_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `reservation_services_services_id_foreign` FOREIGN KEY (`SERVICES_ID`) REFERENCES `services` (`SERVICES_ID`) ON DELETE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
