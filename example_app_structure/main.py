"""
Multi-App Reflex Platform - Main Entry Point
This file orchestrates multiple Reflex applications with shared components.
"""
import reflex as rx
from typing import List, Dict
import os

# Import your individual apps
from apps.dashboard.dashboard import app as dashboard_app, DashboardState
from apps.analytics.analytics import app as analytics_app, AnalyticsState
from apps.settings.settings import app as settings_app, SettingsState

# Import shared components
from shared.components.navbar import navbar
from shared.components.sidebar import sidebar
from shared.state.auth_state import AuthState


class AppConfig:
    """Configuration for each application in the platform"""
    apps: List[Dict] = [
        {
            "name": "Dashboard",
            "route": "/dashboard",
            "icon": "home",
            "description": "Main dashboard with overview",
            "app": dashboard_app,
            "state": DashboardState,
        },
        {
            "name": "Analytics",
            "route": "/analytics",
            "icon": "bar-chart",
            "description": "Analytics and reporting",
            "app": analytics_app,
            "state": AnalyticsState,
        },
        {
            "name": "Settings",
            "route": "/settings",
            "icon": "settings",
            "description": "Application settings",
            "app": settings_app,
            "state": SettingsState,
        },
    ]


class MainState(rx.State):
    """Global state for the main platform"""
    current_app: str = "Dashboard"
    is_sidebar_open: bool = True

    def toggle_sidebar(self):
        """Toggle sidebar visibility"""
        self.is_sidebar_open = not self.is_sidebar_open

    def set_current_app(self, app_name: str):
        """Set the current active app"""
        self.current_app = app_name


def index() -> rx.Component:
    """Landing page showing all available applications"""
    return rx.container(
        rx.vstack(
            rx.heading(
                "Reflex Multi-App Platform",
                size="9",
                margin_bottom="1em",
            ),
            rx.text(
                "Welcome to your multi-application platform. Select an application to get started.",
                size="5",
                color_scheme="gray",
                margin_bottom="2em",
            ),
            rx.grid(
                *[
                    rx.link(
                        rx.card(
                            rx.vstack(
                                rx.icon(
                                    tag=app_config["icon"],
                                    size=32,
                                    color_scheme="blue",
                                ),
                                rx.heading(
                                    app_config["name"],
                                    size="6",
                                ),
                                rx.text(
                                    app_config["description"],
                                    size="3",
                                    color_scheme="gray",
                                ),
                                spacing="3",
                                align="center",
                            ),
                            size="3",
                            variant="surface",
                            _hover={"cursor": "pointer", "transform": "translateY(-4px)"},
                            transition="all 0.2s ease",
                        ),
                        href=app_config["route"],
                        text_decoration="none",
                    )
                    for app_config in AppConfig.apps
                ],
                columns="3",
                spacing="4",
                width="100%",
            ),
            spacing="4",
            align="center",
            min_height="80vh",
            justify="center",
        ),
        size="4",
    )


def app_layout(content: rx.Component, app_name: str = "Platform") -> rx.Component:
    """
    Shared layout wrapper for all apps
    Provides consistent navigation and structure
    """
    return rx.box(
        # Top navbar
        navbar(app_name),

        # Main content area with sidebar
        rx.flex(
            # Sidebar (conditional based on state)
            rx.cond(
                MainState.is_sidebar_open,
                sidebar(AppConfig.apps),
                rx.box(),
            ),

            # Main content
            rx.box(
                content,
                flex="1",
                padding="2em",
                width="100%",
            ),

            width="100%",
        ),

        width="100%",
        height="100vh",
        background_color=rx.color("gray", 1),
    )


# Create the main application
app = rx.App(
    theme=rx.theme(
        appearance="light",
        accent_color="blue",
    ),
)

# Add the landing page
app.add_page(
    index,
    route="/",
    title="Reflex Platform",
)

# Add each sub-application with the shared layout
for app_config in AppConfig.apps:
    # Wrap each app's content in the shared layout
    def create_app_page(app_content, app_name):
        def wrapped_page():
            return app_layout(app_content(), app_name)
        return wrapped_page

    app.add_page(
        create_app_page(app_config["app"], app_config["name"]),
        route=app_config["route"],
        title=f"{app_config['name']} - Reflex Platform",
    )


# API routes for health checks and monitoring
@app.api.get("/health")
def health_check():
    """Health check endpoint for load balancer"""
    return {"status": "healthy", "version": "1.0.0"}


@app.api.get("/api/apps")
def list_apps():
    """API endpoint to list all available apps"""
    return {
        "apps": [
            {
                "name": app["name"],
                "route": app["route"],
                "description": app["description"],
            }
            for app in AppConfig.apps
        ]
    }
