import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "VRANQUEST visitors",
  description: "Private visitor list for vranquest.com.",
  robots: { index: false, follow: false },
  icons: {
    icon: "/favicon.svg",
    shortcut: "/favicon.svg",
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en">
      <body className="antialiased">{children}</body>
    </html>
  );
}
