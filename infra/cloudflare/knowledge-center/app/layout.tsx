import type { Metadata } from "next";

import "./global.css";

export const metadata: Metadata = {
  metadataBase: new URL("https://help.autopublishai.com"),
  title: {
    default: "AutoPublish AI Help Center",
    template: "%s · AutoPublish AI Help Center",
  },
  description:
    "The AutoPublish AI knowledge center for hosted blogs, themes, research workflows, publishing, and client-site operations.",
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en" suppressHydrationWarning>
      <body>{children}</body>
    </html>
  );
}
