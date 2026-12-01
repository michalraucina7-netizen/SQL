CREATE SCHEMA IF NOT EXISTS silver;

DROP TABLE IF EXISTS silver.ratings, silver.users, silver.movie_genres,
                     silver.movies, silver.genres, silver.occupations,
                     silver.age_groups CASCADE;

CREATE TABLE silver.age_groups (
    age_group_id  SMALLINT PRIMARY KEY,
    name          TEXT     NOT NULL,
    age_from      SMALLINT NOT NULL,
    age_to        SMALLINT
);

INSERT INTO silver.age_groups (age_group_id, name, age_from, age_to)
SELECT DISTINCT ON (id::smallint)
       id::smallint,
       trim(name),
       CASE WHEN trim(name) ILIKE 'Under%' THEN 0
            ELSE substring(trim(name) FROM '^(\d+)')::smallint END,
       CASE WHEN trim(name) ILIKE 'Under%' THEN substring(trim(name) FROM '(\d+)')::smallint - 1
            WHEN trim(name) ~ '^\d+-\d+$'  THEN substring(trim(name) FROM '-(\d+)$')::smallint
            ELSE NULL END
FROM   bronze.age_group
WHERE  trim(id) ~ '^\d+$'
ORDER  BY id::smallint, _loaded_at DESC;

CREATE TABLE silver.occupations (
    occupation_id SMALLINT PRIMARY KEY,
    name          TEXT     NOT NULL
);

INSERT INTO silver.occupations (occupation_id, name)
SELECT DISTINCT ON (id::smallint) id::smallint, trim(name)
FROM   bronze.occupations
WHERE  trim(id) ~ '^\d+$'
ORDER  BY id::smallint, _loaded_at DESC;

CREATE TABLE silver.genres (
    genre_id  SMALLINT PRIMARY KEY,
    name      TEXT     NOT NULL UNIQUE
);

INSERT INTO silver.genres (genre_id, name)
SELECT DISTINCT ON (id::smallint) id::smallint, trim(name)
FROM   bronze.genres
WHERE  trim(id) ~ '^\d+$'
ORDER  BY id::smallint, _loaded_at DESC;

CREATE TABLE silver.movies (
    movie_id       INTEGER  PRIMARY KEY,
    title          TEXT     NOT NULL,
    title_display  TEXT     NOT NULL,
    release_year   SMALLINT CHECK (release_year BETWEEN 1880 AND 2100)
);

INSERT INTO silver.movies (movie_id, title, title_display, release_year)
SELECT movie_id,
       t,
       regexp_replace(t, '^(.*?), (The|A|An)(\s\(.*\))?$', '\2 \1\3'),
       release_year
FROM (
    SELECT DISTINCT ON (trim(id)::int)
           trim(id)::int                                              AS movie_id,
           trim(regexp_replace(trim(title), '\s*\(\d{4}\)$', ''))     AS t,
           COALESCE(
               CASE WHEN trim(release_year) ~ '^\d{4}$' THEN trim(release_year)::smallint END,
               substring(trim(title) FROM '\((\d{4})\)$')::smallint
           )                                                           AS release_year
    FROM   bronze.movies
    WHERE  trim(id) ~ '^\d+$'
      AND  NULLIF(trim(title), '') IS NOT NULL
    ORDER  BY trim(id)::int, _loaded_at DESC
) s;

CREATE TABLE silver.movie_genres (
    movie_id  INTEGER  NOT NULL REFERENCES silver.movies(movie_id),
    genre_id  SMALLINT NOT NULL REFERENCES silver.genres(genre_id),
    PRIMARY KEY (movie_id, genre_id)
);

INSERT INTO silver.movie_genres (movie_id, genre_id)
SELECT DISTINCT b.movie_id::int, b.genre_id::smallint
FROM   bronze.genres_movies b
JOIN   silver.movies m ON m.movie_id = b.movie_id::int
JOIN   silver.genres g ON g.genre_id = b.genre_id::smallint
WHERE  trim(b.movie_id) ~ '^\d+$'
  AND  trim(b.genre_id) ~ '^\d+$';

CREATE TABLE silver.users (
    user_id        INTEGER  PRIMARY KEY,
    age_group_id   SMALLINT REFERENCES silver.age_groups(age_group_id),
    gender         CHAR(1)  CHECK (gender IN ('M', 'F')),
    occupation_id  SMALLINT REFERENCES silver.occupations(occupation_id),
    zip_code       TEXT,
    zip_code_5     CHAR(5),
    zip_is_valid   BOOLEAN  NOT NULL
);

INSERT INTO silver.users (user_id, age_group_id, gender, occupation_id,
                          zip_code, zip_code_5, zip_is_valid)
SELECT DISTINCT ON (trim(u.id)::int)
       trim(u.id)::int,
       ag.age_group_id,
       CASE upper(trim(u.gender)) WHEN 'M' THEN 'M' WHEN 'F' THEN 'F' END,
       o.occupation_id,
       NULLIF(trim(u.zip_code), ''),
       CASE WHEN trim(u.zip_code) ~ '^\d{5}(-\d{4})?$' THEN left(trim(u.zip_code), 5) END,
       COALESCE(trim(u.zip_code) ~ '^\d{5}(-\d{4})?$', false)
FROM   bronze.users u
LEFT   JOIN silver.age_groups  ag ON ag.age_group_id  = NULLIF(trim(u.age), '')::smallint
LEFT   JOIN silver.occupations o  ON o.occupation_id  = NULLIF(trim(u.occupation_id), '')::smallint
WHERE  trim(u.id) ~ '^\d+$'
ORDER  BY trim(u.id)::int, u._loaded_at DESC;

CREATE TABLE silver.ratings (
    rating_id  BIGINT    PRIMARY KEY,
    user_id    INTEGER   NOT NULL REFERENCES silver.users(user_id),
    movie_id   INTEGER   NOT NULL REFERENCES silver.movies(movie_id),
    rating     SMALLINT  NOT NULL CHECK (rating BETWEEN 1 AND 5),
    rated_at   TIMESTAMP,
    UNIQUE (user_id, movie_id)
);

INSERT INTO silver.ratings (rating_id, user_id, movie_id, rating, rated_at)
SELECT DISTINCT ON (user_id, movie_id)
       rating_id, user_id, movie_id, rating, rated_at
FROM (
    SELECT trim(r.id)::bigint                       AS rating_id,
           trim(r.user_id)::int                     AS user_id,
           trim(r.movie_id)::int                    AS movie_id,
           round(trim(r.rating)::numeric)::smallint AS rating,
           CASE WHEN trim(r.rated_at) ~ '^\d+$'
                     THEN to_timestamp(trim(r.rated_at)::bigint) AT TIME ZONE 'UTC'
                WHEN trim(r.rated_at) ~ '^\d{4}-\d{2}-\d{2}'
                     THEN trim(r.rated_at)::timestamp
           END                                      AS rated_at
    FROM   bronze.ratings r
    WHERE  trim(r.id)       ~ '^\d+$'
      AND  trim(r.user_id)  ~ '^\d+$'
      AND  trim(r.movie_id) ~ '^\d+$'
      AND  trim(r.rating)   ~ '^\d+(\.\d+)?$'
) x
WHERE  rating BETWEEN 1 AND 5
  AND  EXISTS (SELECT 1 FROM silver.users  u WHERE u.user_id  = x.user_id)
  AND  EXISTS (SELECT 1 FROM silver.movies m WHERE m.movie_id = x.movie_id)
ORDER  BY user_id, movie_id, rated_at DESC NULLS LAST, rating_id DESC;

CREATE INDEX ON silver.ratings (movie_id);
CREATE INDEX ON silver.movie_genres (genre_id);

SELECT 'age_groups'   AS tbl, (SELECT count(*) FROM bronze.age_group)     AS bronze, (SELECT count(*) FROM silver.age_groups)   AS silver UNION ALL
SELECT 'occupations',          (SELECT count(*) FROM bronze.occupations),            (SELECT count(*) FROM silver.occupations)  UNION ALL
SELECT 'genres',               (SELECT count(*) FROM bronze.genres),                 (SELECT count(*) FROM silver.genres)       UNION ALL
SELECT 'movies',               (SELECT count(*) FROM bronze.movies),                 (SELECT count(*) FROM silver.movies)       UNION ALL
SELECT 'movie_genres',         (SELECT count(*) FROM bronze.genres_movies),          (SELECT count(*) FROM silver.movie_genres) UNION ALL
SELECT 'users',                (SELECT count(*) FROM bronze.users),                  (SELECT count(*) FROM silver.users)        UNION ALL
SELECT 'ratings',              (SELECT count(*) FROM bronze.ratings),                (SELECT count(*) FROM silver.ratings);
