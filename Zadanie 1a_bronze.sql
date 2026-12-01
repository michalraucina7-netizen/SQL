CREATE SCHEMA IF NOT EXISTS bronze;

DROP TABLE IF EXISTS bronze.age_group, bronze.genres, bronze.genres_movies,
                     bronze.movies, bronze.occupations, bronze.ratings, bronze.users;

CREATE TABLE bronze.age_group (
    id            TEXT,
    name          TEXT,
    _source_file  TEXT        DEFAULT 'age_group.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE bronze.genres (
    id            TEXT,
    name          TEXT,
    _source_file  TEXT        DEFAULT 'genres.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE bronze.genres_movies (
    id            TEXT,
    movie_id      TEXT,
    genre_id      TEXT,
    _source_file  TEXT        DEFAULT 'genres_movies.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE bronze.movies (
    id            TEXT,
    title         TEXT,
    release_year  TEXT,
    _source_file  TEXT        DEFAULT 'movies.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE bronze.occupations (
    id            TEXT,
    name          TEXT,
    _source_file  TEXT        DEFAULT 'occupations.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE bronze.ratings (
    id            TEXT,
    user_id       TEXT,
    movie_id      TEXT,
    rating        TEXT,
    rated_at      TEXT,
    _source_file  TEXT        DEFAULT 'ratings.csv',
    _loaded_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE bronze.users (
    id             TEXT,
    age            TEXT,
    gender         TEXT,
    occupation_id  TEXT,
    zip_code       TEXT,
    _source_file   TEXT        DEFAULT 'users.csv',
    _loaded_at     TIMESTAMPTZ DEFAULT now()
);

\copy bronze.age_group     (id, name)                               FROM 'age_group.csv'     WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy bronze.genres        (id, name)                               FROM 'genres.csv'        WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy bronze.genres_movies (id, movie_id, genre_id)                 FROM 'genres_movies.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy bronze.movies        (id, title, release_year)                FROM 'movies.csv'        WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy bronze.occupations   (id, name)                               FROM 'occupations.csv'   WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy bronze.users         (id, age, gender, occupation_id, zip_code) FROM 'users.csv'       WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy bronze.ratings       (id, user_id, movie_id, rating, rated_at) FROM 'ratings.csv'      WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
