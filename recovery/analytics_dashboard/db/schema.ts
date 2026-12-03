import { index, integer, sqliteTable, text } from "drizzle-orm/sqlite-core";
export const visits = sqliteTable("visits", {
  id: text("id").primaryKey(),
  visitedAt: integer("visited_at").notNull(),
  ip: text("ip").notNull(),
  country: text("country").notNull(),
  region: text("region").notNull(),
  city: text("city").notNull(),
  name: text("name").notNull().default(""),
  browser: text("browser").notNull().default(""),
}, (table) => [index("visits_time").on(table.visitedAt), index("visits_ip_time").on(table.ip, table.visitedAt)]);
export const loginAttempts = sqliteTable("login_attempts", {
  id: text("id").primaryKey(),
  ip: text("ip").notNull(),
  at: integer("at").notNull(),
}, (table) => [index("login_ip_time").on(table.ip, table.at)]);
