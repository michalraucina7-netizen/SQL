CREATE SCHEMA IF NOT EXISTS gold;

DROP VIEW  IF EXISTS gold.vw_genre_by_demography, gold.vw_genre_stats, gold.vw_movie_stats;
DROP TABLE IF EXISTS gold.fact_ratings, gold.bridge_movie_genre, gold.dim_date,
                     gold.dim_genre, gold.dim_movie, gold.dim_user CASCADE;

CREATE TABLE gold.dim_user (
    user_id          INTEGER  PRIMARY KEY,
    gender           CHAR(1),
    gender_name      TEXT,
    age_group_id     SMALLINT,
    age_group        TEXT,
    occupation_id    SMALLINT,
    occupation       TEXT,
    zip_code         TEXT,
    zip_code_5       CHAR(5),
    zip_region       CHAR(1)
);

INSERT INTO gold.dim_user
SELECT u.user_id,
       u.gender,
       CASE u.gender WHEN 'M' THEN 'Male' WHEN 'F' THEN 'Female' ELSE 'Unknown' END,
       u.age_group_id,
       COALESCE(ag.name, 'Unknown'),
       u.occupation_id,
       COALESCE(o.name, 'Unknown'),
       u.zip_code,
       u.zip_code_5,
       left(u.zip_code_5, 1)
FROM   silver.users u
LEFT   JOIN silver.age_groups  ag USING (age_group_id)
LEFT   JOIN silver.occupations o  USING (occupation_id);

CREATE TABLE gold.dim_movie (
    movie_id       INTEGER  PRIMARY KEY,
    title          TEXT     NOT NULL,
    title_display  TEXT     NOT NULL,
    release_year   SMALLINT,
    decade         SMALLINT,
    genres         TEXT,
    genre_count    SMALLINT
);

INSERT INTO gold.dim_movie
SELECT m.movie_id,
       m.title,
       m.title_display,
       m.release_year,
       (m.release_year / 10) * 10,
       string_agg(g.name, '|' ORDER BY g.name),
       count(g.genre_id)
FROM   silver.movies m
LEFT   JOIN silver.movie_genres mg USING (movie_id)
LEFT   JOIN silver.genres g        USING (genre_id)
GROUP  BY m.movie_id, m.title, m.title_display, m.release_year;

CREATE TABLE gold.dim_genre (
    genre_id  SMALLINT PRIMARY KEY,
    genre     TEXT     NOT NULL
);

INSERT INTO gold.dim_genre
SELECT genre_id, name FROM silver.genres;

CREATE TABLE gold.bridge_movie_genre (
    movie_id  INTEGER       NOT NULL REFERENCES gold.dim_movie(movie_id),
    genre_id  SMALLINT      NOT NULL REFERENCES gold.dim_genre(genre_id),
    weight    NUMERIC(5,4)  NOT NULL,
    PRIMARY KEY (movie_id, genre_id)
);

INSERT INTO gold.bridge_movie_genre
SELECT mg.movie_id,
       mg.genre_id,
       round(1.0 / count(*) OVER (PARTITION BY mg.movie_id), 4)
FROM   silver.movie_genres mg;

CREATE TABLE gold.dim_date (
    date_key     INTEGER  PRIMARY KEY,
    full_date    DATE     NOT NULL,
    year         SMALLINT NOT NULL,
    quarter      SMALLINT NOT NULL,
    month        SMALLINT NOT NULL,
    month_name   TEXT     NOT NULL,
    day          SMALLINT NOT NULL,
    day_of_week  SMALLINT NOT NULL,
    day_name     TEXT     NOT NULL,
    is_weekend   BOOLEAN  NOT NULL
);

INSERT INTO gold.dim_date
SELECT to_char(d, 'YYYYMMDD')::int,
       d::date,
       extract(year    FROM d),
       extract(quarter FROM d),
       extract(month   FROM d),
       trim(to_char(d, 'Month')),
       extract(day     FROM d),
       extract(isodow  FROM d),
       trim(to_char(d, 'Day')),
       extract(isodow  FROM d) IN (6, 7)
FROM   generate_series(
           (SELECT COALESCE(min(rated_at)::date, current_date) FROM silver.ratings),
           (SELECT COALESCE(max(rated_at)::date, current_date) FROM silver.ratings),
           interval '1 day'
       ) AS d;

CREATE TABLE gold.fact_ratings (
    rating_id  BIGINT     PRIMARY KEY,
    user_id    INTEGER    NOT NULL REFERENCES gold.dim_user(user_id),
    movie_id   INTEGER    NOT NULL REFERENCES gold.dim_movie(movie_id),
    date_key   INTEGER             REFERENCES gold.dim_date(date_key),
    rating     SMALLINT   NOT NULL,
    rated_at   TIMESTAMP
);

INSERT INTO gold.fact_ratings
SELECT r.rating_id,
       r.user_id,
       r.movie_id,
       to_char(r.rated_at, 'YYYYMMDD')::int,
       r.rating,
       r.rated_at
FROM   silver.ratings r;

CREATE INDEX ON gold.fact_ratings (movie_id);
CREATE INDEX ON gold.fact_ratings (user_id);
CREATE INDEX ON gold.fact_ratings (date_key);

CREATE VIEW gold.vw_movie_stats AS
WITH g AS (SELECT avg(rating)::numeric AS c FROM gold.fact_ratings),
     s AS (
        SELECT movie_id,
               count(*)                       AS rating_count,
               avg(rating)::numeric           AS avg_rating,
               count(*) FILTER (WHERE rating >= 4) AS positive_count
        FROM   gold.fact_ratings
        GROUP  BY movie_id
     )
SELECT m.movie_id,
       m.title_display,
       m.release_year,
       m.genres,
       COALESCE(s.rating_count, 0)                              AS rating_count,
       round(s.avg_rating, 3)                                   AS avg_rating,
       round(100.0 * s.positive_count / NULLIF(s.rating_count, 0), 1) AS pct_positive,
       round((s.rating_count * s.avg_rating + 50 * g.c) / (s.rating_count + 50), 3) AS weighted_rating
FROM   gold.dim_movie m
LEFT   JOIN s USING (movie_id)
CROSS  JOIN g;

CREATE VIEW gold.vw_genre_stats AS
SELECT dg.genre,
       count(DISTINCT b.movie_id)        AS movie_count,
       count(f.rating_id)                AS rating_count,
       round(avg(f.rating), 3)           AS avg_rating,
       round(sum(b.weight), 1)           AS weighted_rating_count
FROM   gold.dim_genre dg
JOIN   gold.bridge_movie_genre b USING (genre_id)
LEFT   JOIN gold.fact_ratings f   USING (movie_id)
GROUP  BY dg.genre;

CREATE VIEW gold.vw_genre_by_demography AS
SELECT dg.genre,
       u.gender_name,
       u.age_group_id,
       u.age_group,
       count(*)                 AS rating_count,
       round(avg(f.rating), 3)  AS avg_rating
FROM   gold.fact_ratings f
JOIN   gold.dim_user u            USING (user_id)
JOIN   gold.bridge_movie_genre b  USING (movie_id)
JOIN   gold.dim_genre dg          USING (genre_id)
GROUP  BY dg.genre, u.gender_name, u.age_group_id, u.age_group;
