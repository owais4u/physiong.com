# Shared assets

Use this directory for brand and product assets that are shared across applications or documentation.

```text
assets/
├── logos/       # Product and brand logos
├── images/      # Product imagery, illustrations, and screenshots
├── banners/     # Marketing and in-app banners
└── icons/       # Custom icons and small graphics
```

## Guidelines

- Keep source files in the most relevant category and use descriptive, lowercase, hyphenated filenames.
- Prefer SVG for clean vector logos and icons; use PNG for transparent raster graphics and JPEG/WebP for photographic images. Keep the supplied source format when conversion could reduce quality.
- Include dimensions or intended use in filenames only when a specific size is required, such as `homepage-hero-1600x600.webp`.
- Record the source, creator, and usage rights for third-party assets before adding them. Do not commit assets with unclear licensing.
- Keep app-specific assets alongside the app when they are not shared; use this root folder for shared brand assets.

## Current brand assets

- [PhysioNG logo](logos/physiong-logo.png) — supplied raster logo, PNG, 1254 × 1254 px.
- [PhysioNG vector logo](logos/physiong-logo.svg) — supplied transparent SVG used for the web and portal headers.
- [Raushni-ESWT trust logo](logos/raushni-eswt-trust.png) — supplied transparent footer logo, tightly cropped to 801 × 814 px while retaining the original artwork resolution.

## Current stock photography

- [Physiotherapy assessment](images/physiotherapy-assessment.jpg) — image by [Neuro Equilibrium](https://unsplash.com/photos/doctor-assisting-patient-on-a-scale-U0BBvZjCeOQ), free under the [Unsplash License](https://unsplash.com/license).
- [Clinic treatment room](images/clinic-treatment-room.jpg) — user-supplied JPEG, 1280 × 920 px; displayed with proportional cover cropping where its layout requires it.
- [Dr. Khushnoor Alam profile image](images/dr-khushnoor-alam-profile.jpeg) — user-supplied JPEG, 1208 × 1280 px; displayed whole with its original aspect ratio.
- [Dr. Khushnoor Alam portrait](images/dr-khushnoor-alam-portrait.jpeg) — user-supplied JPEG, 1200 × 1600 px; used in the clinic dashboard avatar with a circular crop.

The MVP web app serves optimized copies from `apps/web/public/images/` for local image delivery.
