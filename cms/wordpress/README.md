# PhysioNG WordPress Content CMS

This is a headless editorial CMS for public PhysioNG website content. It runs in its own Docker Compose stack, with MariaDB for content and a persistent uploads volume for media. The Next.js website remains the public experience; the WordPress REST API is the content source for future frontend integration.

## Local setup

Requirements: Docker Engine with Compose v2, OpenSSL, and pnpm.

    pnpm cms:up

The setup script generates a mode-restricted `.env.cms` containing random database credentials and WordPress authentication salts, builds the WordPress image, and starts WordPress and MariaDB. Open the `WORDPRESS_SITE_URL` value in `.env.cms` and append `/wp-admin/install.php` to complete the first-run wizard. Choose a unique administrator username and a strong password; the CMS does not create a default admin user. After installation, open **Plugins → Installed Plugins** and activate **PhysioNG Content Studio**.

The CMS listens only on 127.0.0.1 by default (port 8080 unless overridden in `.env.cms`). The standard web-only Docker command does not start WordPress. Use these commands to operate it:

    pnpm cms:status
    pnpm cms:logs
    pnpm cms:backup
    pnpm cms:down

The restore command, pnpm cms:restore <database.sql.gz> <uploads.tar.gz>, requires typing RESTORE and replaces the current CMS database and uploads. Backups are stored under .local-backups/wordpress/, which is excluded from Git.

## Editorial model

PhysioNG Content Studio adds these Gutenberg-enabled content types:

| Content type | Public path | REST collection |
| --- | --- | --- |
| Articles | /articles/ | /wp-json/wp/v2/articles |
| Condition Guides | /conditions/ | /wp-json/wp/v2/conditions |
| Exercise Guides | /exercise-guides/ | /wp-json/wp/v2/exercise-guides |
| FAQs | /faqs/ | /wp-json/wp/v2/faqs |

Specialties and Content Topics are shared taxonomies. Standard WordPress roles (Administrator, Editor, Author, Contributor, and Subscriber) are available; grant only the role needed for each person's editorial workflow. Public REST requests return published content; authenticated editorial actions use WordPress permissions. The health endpoint is /wp-json/physiong/v1/health.

Before publication, have a qualified clinician review clinical claims, attribute authors and reviewers, check accessibility and image rights, and include an appropriate educational-care disclaimer. Keep patient records and personally identifiable health information out of this CMS.

## Configuration and persistence

- .env.cms is generated locally and ignored by Git. Never commit it or reuse its local credentials in production.
- MariaDB and uploaded media persist in named Docker volumes.
- The application image includes the version-controlled PhysioNG Content Studio plugin.
- WordPress file editing and dashboard-based file/plugin updates are disabled. Upgrade the WordPress base image and plugin through reviewed source changes and rebuild the container.
- Change WORDPRESS_SITE_URL in .env.cms before starting when using a different local URL. For public use, host WordPress separately on HTTPS (for example, cms.physiong.com) with managed secrets, persistent storage, backups, monitoring, and a supported update process.
- The WordPress image is not deployed by Vercel. Vercel currently hosts the Next.js frontend; the CMS requires its own container-capable host and database.

WordPress uses its standard REST API. Next.js does not yet fetch CMS content automatically; connect it using a server-side CMS URL, and never expose a WordPress Application Password in a NEXT_PUBLIC_* variable. For integrations, use an HTTPS-only, revocable WordPress Application Password with a least-privilege user.

## Container operations

    docker compose --env-file .env.cms -f docker-compose.yml -f docker-compose.cms.yml ps
    docker compose --env-file .env.cms -f docker-compose.yml -f docker-compose.cms.yml logs -f wordpress wordpress-db
    docker compose --env-file .env.cms -f docker-compose.yml -f docker-compose.cms.yml stop wordpress wordpress-db

To remove containers while retaining content, use docker compose --env-file .env.cms -f docker-compose.yml -f docker-compose.cms.yml down. Do not add --volumes unless you intend to erase the WordPress database and media.
