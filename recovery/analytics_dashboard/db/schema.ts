import { index, integer, primaryKey, sqliteTable, text } from "drizzle-orm/sqlite-core";
export const players = sqliteTable("players", {
  id: text("id").primaryKey(), name: text("name").notNull().default(""),
  firstSeen: integer("first_seen").notNull(), lastSeen: integer("last_seen").notNull(),
  sessions: integer("sessions").notNull().default(0),
  elapsedMs: integer("elapsed_ms").notNull().default(0),
  focusedMs: integer("focused_ms").notNull().default(0),
  playMs: integer("play_ms").notNull().default(0),
  assisted: integer("assisted").notNull().default(0),
}, table => [index("players_last_seen").on(table.lastSeen)]);
export const playerLevels = sqliteTable("player_levels", {
  playerId: text("player_id").notNull(), map: text("map").notNull(),
  score: integer("score").notNull().default(0), completedAt: integer("completed_at").notNull(),
}, table => [primaryKey({columns: [table.playerId, table.map]})]);
export const visits = sqliteTable("visits", {
  id: text("id").primaryKey(),
  visitedAt: integer("visited_at").notNull(),
  ip: text("ip").notNull(),
  country: text("country").notNull(),
  region: text("region").notNull(),
  city: text("city").notNull(),
  name: text("name").notNull().default(""),
  browser: text("browser").notNull().default(""),
  playerId: text("player_id"), lastSeen: integer("last_seen"),
  elapsedMs: integer("elapsed_ms").notNull().default(0),
  focusedMs: integer("focused_ms").notNull().default(0),
  playMs: integer("play_ms").notNull().default(0),
  currentMap: text("current_map").notNull().default(""),
  status: text("status", {enum: ["unknown", "loading", "title", "playing", "paused", "background", "stalled"]}).notNull().default("unknown"),
  startupError: text("startup_error").notNull().default(""),
  engineSeen: integer("engine_seen").notNull().default(0),
  seq: integer("seq").notNull().default(0),
}, (table) => [index("visits_time").on(table.visitedAt), index("visits_ip_time").on(table.ip, table.visitedAt), index("visits_player_time").on(table.playerId, table.visitedAt)]);
export const loginAttempts = sqliteTable("login_attempts", {
  id: text("id").primaryKey(),
  ip: text("ip").notNull(),
  at: integer("at").notNull(),
}, (table) => [index("login_ip_time").on(table.ip, table.at)]);
