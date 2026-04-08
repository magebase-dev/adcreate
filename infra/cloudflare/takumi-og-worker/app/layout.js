export const metadata = {
  title: "AutoPublish AI OG Worker",
  description:
    "Dedicated OpenNext worker for Takumi-generated Open Graph images.",
};

export default function RootLayout({ children }) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
