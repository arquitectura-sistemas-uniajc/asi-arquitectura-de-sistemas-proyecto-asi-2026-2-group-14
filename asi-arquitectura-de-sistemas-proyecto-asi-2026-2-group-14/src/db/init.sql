-- Base de datos de VotoU: Votaciones estudiantiles.
-- Se ejecuta solo la primera vez que PostgreSQL arranca con el volumen vacio.

-- Planchas
CREATE TABLE IF NOT EXISTS items (
  id        SERIAL PRIMARY KEY,
  nombre    TEXT NOT NULL,          -- Plancha
  detalle   TEXT NOT NULL,          -- Candidatura
  categoria TEXT NOT NULL,          -- Cargo
  cantidad  NUMERIC(14,2) NOT NULL   -- Votos
);

-- Votantes registrados
CREATE TABLE IF NOT EXISTS registros (
  id      SERIAL PRIMARY KEY,
  item_id INTEGER REFERENCES items(id),
  persona TEXT NOT NULL UNIQUE,            -- Código estudiantil
  monto   NUMERIC(14,2),
  fecha   TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO items (nombre, detalle, categoria, cantidad) VALUES
  ('Plancha 1 · Unidos por la U', 'Laura Gómez y Andrés Pérez', 'Representación estudiantil', 0),
  ('Plancha 2 · Campus Vivo', 'Mateo Rincón y Sofía Díaz', 'Representación estudiantil', 0),
  ('Plancha 3 · Voz Joven', 'Isabella Cruz y Tomás León', 'Representación estudiantil', 0),
  ('Voto en blanco', 'Ninguna candidatura', 'Representación estudiantil', 0);
