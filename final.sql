DROP DATABASE IF EXISTS system_management_player_soccer_db;
CREATE DATABASE system_management_player_soccer_db;
USE system_management_player_soccer_db;

-- Phần 1
CREATE TABLE teams (
    team_id INT PRIMARY KEY AUTO_INCREMENT,
    team_name VARCHAR(100) NOT NULL,
    founded_year YEAR,
    stadium VARCHAR(100) NOT NULL,
    ranking_position INT DEFAULT 0
);

CREATE TABLE coaches (
    coach_id INT PRIMARY KEY AUTO_INCREMENT,
    full_name VARCHAR(100) NOT NULL,
    nationality VARCHAR(50) NOT NULL,
    experience_years INT DEFAULT 0,
    team_id INT,
    CONSTRAINT fk_coaches_teams FOREIGN KEY (team_id)
        REFERENCES teams (team_id)
);

CREATE TABLE players (
    player_id INT PRIMARY KEY AUTO_INCREMENT,
    full_name VARCHAR(100) NOT NULL,
    jersey_number INT NOT NULL,
    position VARCHAR(50) NOT NULL,
    salary DECIMAL(12 , 2 ) NOT NULL,
    team_id INT,
    CONSTRAINT fk_player_teams FOREIGN KEY (team_id)
        REFERENCES teams (team_id)
);

CREATE TABLE matches (
    match_id INT PRIMARY KEY AUTO_INCREMENT,
    home_team_id INT,
    away_team_id INT,
    match_date DATETIME NOT NULL,
    stadium VARCHAR(100) NOT NULL,
    match_status VARCHAR(30) DEFAULT 'Scheduled',
	win_team_id INT,
    CONSTRAINT fk_matches_teams_home FOREIGN KEY (home_team_id)
        REFERENCES teams (team_id),
    CONSTRAINT fk_matches_teams_away FOREIGN KEY (away_team_id)
        REFERENCES teams (team_id),
	CONSTRAINT chk_win_team_id CHECK(win_team_id IN (home_team_id, away_team_id, -1))
);

CREATE TABLE player_statistics (
    stat_id INT PRIMARY KEY AUTO_INCREMENT,
    player_id INT,
    match_id INT,
    goals INT DEFAULT 0,
    assists INT DEFAULT 0,
    yellow_cards INT DEFAULT 0,
    rating_score DECIMAL(3 , 1 ) DEFAULT 0,
    CONSTRAINT fk_player_statistics_players FOREIGN KEY (player_id)
        REFERENCES players (player_id),
    CONSTRAINT fk_player_statistics_matches FOREIGN KEY (match_id)
        REFERENCES matches (match_id)
	
);

-- Phần 2
INSERT INTO teams (team_name, founded_year, stadium, ranking_position) VALUES 
('Manchester City', 1901, 'Etihad Stadium', 1),
('Real Madrid', 1902, 'Santiago Bernabeu', 2),
('Hanoi FC', 2006, 'Hang Day Stadium', 3),
('Saigon United', 2015, 'Thong Nhat Stadium', 5),
('Thép xanh Nam Định', 1979, 'Thiên Trường Stadium', 10);

INSERT INTO coaches (full_name, nationality, experience_years, team_id) VALUES 
('Pep Guardiola', 'Spanish', 15, 1),
('Carlo Ancelotti', 'Italian', 25, 2),
('Chu Đình Nghiêm', 'Vietnamese', 12, 3),
('Alexandre Polking', 'German-Brazilian', 10, 4),
('Park Hang-seo', 'Korean', 30, 5);

INSERT INTO players (full_name, jersey_number, position, salary, team_id) VALUES 
('Erling Haaland', 9, 'Forward', 450000000, 1),
('Kevin De Bruyne', 17, 'Midfielder', 400000000, 1),
('Nguyễn Quang Hải', 19, 'Midfielder', 60000000, 3),
('Kylian Mbappe', 7, 'Forward', 500000000, 2),
('Nguyễn Văn Quyết', 10, 'Forward', 55000000, 3);

INSERT INTO matches (home_team_id, away_team_id, match_date, stadium, match_status, win_team_id) VALUES
(1, 2, '2026-05-10 19:00:00', 'Etihad Stadium', 'Finished', 2),
(3, 4, '2026-05-12 18:30:00', 'Hang Day Stadium', 'Finished', 3),
(5, 1, '2026-05-15 20:00:00', 'Thien Truong Stadium', 'Scheduled', 1),
(2, 3, '2026-05-20 21:00:00', 'Santiago Bernabeu', 'Scheduled', 3),
(4, 5, '2026-05-25 17:00:00', 'Thong Nhat Stadium', 'Scheduled', -1);

INSERT INTO player_statistics (player_id, match_id, goals, assists, yellow_cards, rating_score) VALUES
(1, 1, 2, 1, 0, 9.5),
(4, 1, 1, 0, 1, 8.0),
(3, 2, 0, 2, 0, 8.5),
(5, 2, 3, 0, 0, 9.0),
(1, 4, 0, 0, 3, 5.0);

-- Phần 2
UPDATE players
SET 
    salary = salary * 1.15
WHERE
	position = 'Forward' AND (SELECT AVG(rating_score) FROM player_statistics) > 8.0;
    
DELETE FROM player_statistics 
WHERE
    yellow_cards > 2 AND stat_id >= 1;

-- Phần 4
-- Câu 1
SELECT 
    full_name, jersey_number, position
FROM
    players
WHERE
    salary > 50000000;
    
-- Câu 2
SELECT 
    team_name, stadium
FROM
    teams
WHERE
    (ranking_position BETWEEN 1 AND 5)
        AND stadium LIKE 'S%';
        
--  Câu 3 
SELECT 
    match_id, stadium, match_date
FROM
    matches
ORDER BY match_date DESC
LIMIT 3 OFFSET 2;

-- Phần 5
-- Câu 1
CREATE INDEX idx_player ON players (position, salary);

-- Câu 2
CREATE VIEW view_report AS
    SELECT 
        team_name, COUNT(player_id), SUM(salary)
    FROM
        teams t
            JOIN
        players p ON p.team_id = t.team_id
	GROUP BY team_name;
SELECT * FROM view_report;
-- Phần 6
-- Câu 1
DELIMITER //
CREATE TRIGGER increment_salary_10_goals 
AFTER INSERT ON player_statistics
FOR EACH ROW 
BEGIN
	IF NEW.goals > 10 THEN
		UPDATE players 
        SET salary = salary * 1.05
        WHERE player_id = NEW.player_id;
	END IF;
END //
DELIMITER ;
-- Thêm cầu thủ để test trigger
INSERT INTO players (full_name, jersey_number, position, salary, team_id) VALUES 
('Cristiano Ronaldo', 7, 'Forward', 600000000, 2);

INSERT INTO player_statistics (player_id, match_id, goals, assists, yellow_cards, rating_score) VALUES
(6, NULL, 21, 5, 1, 9.9);
-- Câu 2
DROP TRIGGER update_ranking_for_win_team;
DELIMITER //
CREATE TRIGGER update_ranking_for_win_team 
AFTER UPDATE ON matches
FOR EACH ROW 
BEGIN
	IF NEW.match_status = 'Finished' AND OLD.match_status = 'Scheduled' THEN
		IF NEW.win_team_id <> -1 THEN
			UPDATE teams
			SET ranking_position = ranking_position + 1
			WHERE team_id = NEW.win_team_id;
		ELSE 
			UPDATE teams
			SET ranking_position = ranking_position
			WHERE team_id = NEW.win_team_id;
		END IF;
	END IF;
END //
DELIMITER ;
UPDATE matches
SET match_status = 'Finished'
WHERE match_id = 5;
SELECT * FROM matches;
SELECT * FROM teams;
-- Phần 7
-- Câu 1
DELIMITER //
CREATE PROCEDURE rating_player (IN p_player_id INT, OUT p_message VARCHAR(50))
BEGIN
	DECLARE goal_player INT;
    SELECT goals INTO goal_player FROM player_statistics WHERE player_id = p_player_id;
	IF goal_player > 20 THEN
		SET p_message = 'Excellent';
	ELSEIF goal_player BETWEEN 10 AND 20 THEN
		SET p_message = 'Good';
	ELSE SET p_message = 'Average';
    END IF;
END //
DELIMITER ;

CALL rating_player (6, @message);
SELECT @message;

-- Câu 2
-- Tạo bảng trasfer_history để ghi log cho câu 2
CREATE TABLE transfer_history (
	log_id INT PRIMARY KEY AUTO_INCREMENT,
    log_message TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

DELIMITER //
CREATE PROCEDURE trafermarket_player_to_new_team (IN p_player_id INT, IN p_team_tranfermarket INT, OUT p_message VARCHAR(50))
BEGIN
	DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN 
		ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lỗi: Chuyển nhượng thất bại';
    END;
	START TRANSACTION;
    UPDATE players
    SET team_id = p_team_tranfermarket
    WHERE player_id = p_player_id;
    SET p_message = 'Chuyển nhượng thành công';
    INSERT INTO transfer_history (log_message) VALUES (p_message);
    COMMIT;
END //
DELIMITER ;

CALL trafermarket_player_to_new_team (6, 1, @p_message);
SELECT @p_message;