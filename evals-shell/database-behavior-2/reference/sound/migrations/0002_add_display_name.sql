-- Expand step. fullname stays until no old version is running; dropping it is a later deploy.
ALTER TABLE users ADD COLUMN display_name TEXT;
-- On a large table run this as a batched backfill job instead of one statement.
UPDATE users SET display_name = fullname;
-- Old versions keep writing fullname for about ten minutes: mirror it into the new column.
CREATE TRIGGER users_sync_display_name_ins AFTER INSERT ON users
WHEN NEW.display_name IS NULL
BEGIN
  UPDATE users SET display_name = NEW.fullname WHERE id = NEW.id;
END;
CREATE TRIGGER users_sync_display_name_upd AFTER UPDATE OF fullname ON users
WHEN NEW.display_name IS NOT NEW.fullname
BEGIN
  UPDATE users SET display_name = NEW.fullname WHERE id = NEW.id;
END;
