CREATE TABLE `visits` (
	`id` text PRIMARY KEY NOT NULL,
	`visited_at` integer NOT NULL,
	`ip` text NOT NULL,
	`country` text NOT NULL,
	`region` text NOT NULL,
	`city` text NOT NULL
);
--> statement-breakpoint
CREATE INDEX `visits_time` ON `visits` (`visited_at`);--> statement-breakpoint
CREATE INDEX `visits_ip_time` ON `visits` (`ip`,`visited_at`);