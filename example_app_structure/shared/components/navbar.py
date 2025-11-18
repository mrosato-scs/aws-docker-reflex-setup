"""
Shared Navbar Component
Reusable navigation bar for all apps
"""
import reflex as rx
from shared.state.auth_state import AuthState


def navbar(app_name: str = "Platform") -> rx.Component:
    """
    Global navigation bar component

    Args:
        app_name: Name of the current app
    """
    return rx.box(
        rx.hstack(
            # Logo and app name
            rx.hstack(
                rx.icon(
                    tag="zap",
                    size=24,
                    color_scheme="blue",
                ),
                rx.heading(
                    f"Reflex {app_name}",
                    size="6",
                ),
                spacing="2",
            ),

            # Spacer
            rx.spacer(),

            # Navigation links
            rx.hstack(
                rx.link(
                    rx.button(
                        "Dashboard",
                        variant="ghost",
                        color_scheme="gray",
                    ),
                    href="/dashboard",
                ),
                rx.link(
                    rx.button(
                        "Analytics",
                        variant="ghost",
                        color_scheme="gray",
                    ),
                    href="/analytics",
                ),
                rx.link(
                    rx.button(
                        "Settings",
                        variant="ghost",
                        color_scheme="gray",
                    ),
                    href="/settings",
                ),
                spacing="2",
            ),

            # User menu
            rx.hstack(
                rx.badge(
                    AuthState.username,
                    color_scheme="blue",
                    size="2",
                ),
                rx.menu.root(
                    rx.menu.trigger(
                        rx.icon_button(
                            rx.icon("user"),
                            size="2",
                            variant="ghost",
                        ),
                    ),
                    rx.menu.content(
                        rx.menu.item("Profile"),
                        rx.menu.item("Logout"),
                    ),
                ),
                spacing="3",
            ),

            justify="between",
            align="center",
            width="100%",
            padding_x="2em",
        ),
        position="sticky",
        top="0",
        z_index="1000",
        background_color=rx.color("gray", 2),
        border_bottom=f"1px solid {rx.color('gray', 6)}",
        padding_y="1em",
        width="100%",
    )
