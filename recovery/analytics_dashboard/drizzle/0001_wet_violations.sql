CREATE TABLE `login_attempts` (
	`id` text PRIMARY KEY NOT NULL,
	`ip` text NOT NULL,
	`at` integer NOT NULL
);
--> statement-breakpoint
CREATE INDEX `login_ip_time` ON `login_attempts` (`ip`,`at`);--> statement-breakpoint
ALTER TABLE `visits` ADD `name` text DEFAULT '' NOT NULL;--> statement-breakpoint
ALTER TABLE `visits` ADD `browser` text DEFAULT '' NOT NULL;