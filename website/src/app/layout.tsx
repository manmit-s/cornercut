import type { Metadata } from "next";
import localFont from "next/font/local";
import { AmbientBackdrop } from "@/components/AmbientBackdrop";
import { Footer } from "@/components/Footer";
import { Navbar } from "@/components/Navbar";
import { RevealOnScroll } from "@/components/RevealOnScroll";
import { SITE, assetPath } from "@/lib/site-config";
import "./globals.css";

const nunito = localFont({
  src: "../fonts/Nunito-Variable.ttf",
  variable: "--font-nunito",
  weight: "200 1000",
  display: "swap",
});

const jetbrainsMono = localFont({
  src: [
    {
      path: "../fonts/JetBrainsMono-Medium.ttf",
      weight: "500",
      style: "normal",
    },
    {
      path: "../fonts/JetBrainsMono-SemiBold.ttf",
      weight: "600",
      style: "normal",
    },
  ],
  variable: "--font-jetbrains-mono",
  display: "swap",
});

export const metadata: Metadata = {
  metadataBase: new URL(SITE.siteUrl),
  title: {
    default: `${SITE.name} — ${SITE.tagline}`,
    template: `%s · ${SITE.name}`,
  },
  description: SITE.description,
  icons: {
    icon: assetPath("/assets/icon.png"),
    apple: assetPath("/assets/icon.png"),
  },
  openGraph: {
    type: "website",
    title: `${SITE.name} — ${SITE.tagline}`,
    description: SITE.description,
    url: `${SITE.siteUrl}/`,
    siteName: SITE.name,
    images: [
      {
        url: assetPath("/assets/feature-graphic.webp"),
        width: 2048,
        height: 1000,
        alt: "CornerCut — Precision Speedcubing Chronometer",
      },
    ],
  },
  twitter: {
    card: "summary_large_image",
    title: `${SITE.name} — ${SITE.tagline}`,
    description: SITE.description,
    images: [assetPath("/assets/feature-graphic.webp")],
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" className={`${nunito.variable} ${jetbrainsMono.variable}`}>
      <body className="flex min-h-screen flex-col font-sans antialiased">
        <RevealOnScroll />
        <AmbientBackdrop />
        <Navbar />
        <main className="flex-1">{children}</main>
        <Footer />
      </body>
    </html>
  );
}
