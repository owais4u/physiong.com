<?php
/**
 * Plugin Name: PhysioNG Content Studio
 * Description: Editorial content types and read-only REST endpoints for PhysioNG's public content site.
 * Version: 1.0.0
 * Requires at least: 6.7
 * Requires PHP: 8.1
 * Author: PhysioNG
 * License: GPL-2.0-or-later
 * Text Domain: physiong-content
 */

if (! defined('ABSPATH')) {
	exit;
}

/**
 * Register the public editorial content model.
 *
 * Content in these types is educational and editorial. Patient records and
 * private clinical information must never be entered into this CMS.
 */
function physiong_content_register_types(): void {
	$types = array(
		'physiong_article' => array(
			'singular' => __('Article', 'physiong-content'),
			'plural' => __('Articles', 'physiong-content'),
			'rest_base' => 'articles',
			'slug' => 'articles',
		),
		'physiong_condition' => array(
			'singular' => __('Condition Guide', 'physiong-content'),
			'plural' => __('Condition Guides', 'physiong-content'),
			'rest_base' => 'conditions',
			'slug' => 'conditions',
		),
		'physiong_exercise' => array(
			'singular' => __('Exercise Guide', 'physiong-content'),
			'plural' => __('Exercise Guides', 'physiong-content'),
			'rest_base' => 'exercise-guides',
			'slug' => 'exercise-guides',
		),
		'physiong_faq' => array(
			'singular' => __('FAQ', 'physiong-content'),
			'plural' => __('FAQs', 'physiong-content'),
			'rest_base' => 'faqs',
			'slug' => 'faqs',
		),
	);

	foreach ($types as $post_type => $type) {
		$labels = array(
			'name' => $type['plural'],
			'singular_name' => $type['singular'],
			'add_new_item' => sprintf(__('Add %s', 'physiong-content'), $type['singular']),
			'edit_item' => sprintf(__('Edit %s', 'physiong-content'), $type['singular']),
			'new_item' => sprintf(__('New %s', 'physiong-content'), $type['singular']),
			'view_item' => sprintf(__('View %s', 'physiong-content'), $type['singular']),
			'search_items' => sprintf(__('Search %s', 'physiong-content'), $type['plural']),
			'not_found' => sprintf(__('No %s found.', 'physiong-content'), strtolower($type['plural'])),
			'menu_name' => $type['plural'],
		);

		register_post_type(
			$post_type,
			array(
				'labels' => $labels,
				'public' => true,
				'publicly_queryable' => true,
				'show_in_rest' => true,
				'rest_base' => $type['rest_base'],
				'has_archive' => $type['slug'],
				'rewrite' => array('slug' => $type['slug'], 'with_front' => false),
				'menu_icon' => 'dashicons-welcome-write-blog',
				'menu_position' => 21,
				'supports' => array('title', 'editor', 'excerpt', 'thumbnail', 'author', 'revisions'),
				'capability_type' => 'post',
				'map_meta_cap' => true,
				'show_in_nav_menus' => true,
				'can_export' => true,
			)
		);
	}

	$taxonomies = array(
		'physiong_specialty' => array(
			'name' => __('Specialties', 'physiong-content'),
			'singular_name' => __('Specialty', 'physiong-content'),
			'rest_base' => 'specialties',
			'hierarchical' => true,
		),
		'physiong_topic' => array(
			'name' => __('Topics', 'physiong-content'),
			'singular_name' => __('Topic', 'physiong-content'),
			'rest_base' => 'content-topics',
			'hierarchical' => true,
		),
	);

	foreach ($taxonomies as $taxonomy => $config) {
		register_taxonomy(
			$taxonomy,
			array_keys($types),
			array(
				'labels' => array(
					'name' => $config['name'],
					'singular_name' => $config['singular_name'],
				),
				'public' => true,
				'show_in_rest' => true,
				'rest_base' => $config['rest_base'],
				'hierarchical' => $config['hierarchical'],
				'show_admin_column' => true,
			)
		);
	}
}
add_action('init', 'physiong_content_register_types');

/**
 * Ensure the public editorial routes work immediately after activation.
 */
function physiong_content_activate(): void {
	physiong_content_register_types();
	flush_rewrite_rules();
}
register_activation_hook(__FILE__, 'physiong_content_activate');

/**
 * Remove stale rewrite rules when the content model is intentionally disabled.
 */
function physiong_content_deactivate(): void {
	flush_rewrite_rules();
}
register_deactivation_hook(__FILE__, 'physiong_content_deactivate');

/**
 * Register a minimal liveness route without revealing environment details.
 */
function physiong_content_register_health_route(): void {
	register_rest_route(
		'physiong/v1',
		'/health',
		array(
			'methods' => WP_REST_Server::READABLE,
			'callback' => static function () {
				return new WP_REST_Response(array('status' => 'ok', 'service' => 'physiong-cms'), 200);
			},
			'permission_callback' => '__return_true',
		)
	);
}
add_action('rest_api_init', 'physiong_content_register_health_route');

/**
 * Add an editorial reminder in the dashboard without changing saved content.
 */
function physiong_content_editorial_notice(): void {
	$screen = get_current_screen();
	if (! $screen || ! current_user_can('edit_posts') || ! in_array($screen->post_type, array('physiong_article', 'physiong_condition', 'physiong_exercise', 'physiong_faq'), true)) {
		return;
	}

	echo '<div class="notice notice-info"><p><strong>' . esc_html__('PhysioNG editorial review:', 'physiong-content') . '</strong> ' . esc_html__('Verify clinical claims with a qualified reviewer, include an author and review date where relevant, and keep patient-identifiable information out of published content.', 'physiong-content') . '</p></div>';
}
add_action('admin_notices', 'physiong_content_editorial_notice');
