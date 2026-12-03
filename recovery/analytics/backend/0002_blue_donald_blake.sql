CREATE TABLE `player_levels` (
	`player_id` text NOT NULL,
	`map` text NOT NULL,
	`score` integer DEFAULT 0 NOT NULL,
	`completed_at` integer NOT NULL,
	PRIMARY KEY(`player_id`, `map`)
);
--> statement-breakpoint
CREATE TABLE `players` (
	`id` text PRIMARY KEY NOT NULL,
	`name` text DEFAULT '' NOT NULL,
	`first_seen` integer NOT NULL,
	`last_seen` integer NOT NULL,
	`sessions` integer DEFAULT 0 NOT NULL,
	`elapsed_ms` integer DEFAULT 0 NOT NULL,
	`focused_ms` integer DEFAULT 0 NOT NULL,
	`play_ms` integer DEFAULT 0 NOT NULL,
	`assisted` integer DEFAULT 0 NOT NULL
);
--> statement-breakpoint
CREATE INDEX `players_last_seen` ON `players` (`last_seen`);--> statement-breakpoint
ALTER TABLE `visits` ADD `player_id` text;--> statement-breakpoint
ALTER TABLE `visits` ADD `last_seen` integer;--> statement-breakpoint
ALTER TABLE `visits` ADD `elapsed_ms` integer DEFAULT 0 NOT NULL;--> statement-breakpoint
ALTER TABLE `visits` ADD `focused_ms` integer DEFAULT 0 NOT NULL;--> statement-breakpoint
ALTER TABLE `visits` ADD `play_ms` integer DEFAULT 0 NOT NULL;--> statement-breakpoint
ALTER TABLE `visits` ADD `current_map` text DEFAULT '' NOT NULL;--> statement-breakpoint
ALTER TABLE `visits` ADD `seq` integer DEFAULT 0 NOT NULL;--> statement-breakpoint
CREATE INDEX `visits_player_time` ON `visits` (`player_id`,`visited_at`);