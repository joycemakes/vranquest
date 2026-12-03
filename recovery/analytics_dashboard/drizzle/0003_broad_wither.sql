ALTER TABLE `visits` ADD `status` text DEFAULT 'unknown' NOT NULL;--> statement-breakpoint
ALTER TABLE `visits` ADD `startup_error` text DEFAULT '' NOT NULL;--> statement-breakpoint
ALTER TABLE `visits` ADD `engine_seen` integer DEFAULT 0 NOT NULL;