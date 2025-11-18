"""
Shared Sidebar Component
Reusable sidebar navigation for all apps
"""
import reflex as rx
from typing import List, Dict


def sidebar(apps: List[Dict]) -> rx.Component:
    """
    Global sidebar navigation component

    Args:
        apps: List of app configurations
    """
    return rx.box(
        rx.vstack(
            rx.heading(
                "Apps",
                size="4",
                margin_bottom="1em",
            ),
            *[
                rx.link(
                    rx.hstack(
                        rx.icon(
                            tag=app["icon"],
                            size=20,
                        ),
                        rx.text(
                            app["name"],
                            size="3",
                        ),
                        spacing="3",
                        padding="0.75em",
                        border_radius="8px",
                        width="100%",
                        _hover={
                            "background_color": rx.color("blue", 3),
                            "cursor": "pointer",
                        },
                    ),
                    href=app["route"],
                    text_decoration="none",
                    width="100%",
                )
                for app in apps
            ],
            spacing="2",
            align="start",
            width="100%",
        ),
        width="250px",
        min_width="250px",
        background_color=rx.color("gray", 2),
        border_right=f"1px solid {rx.color('gray', 6)}",
        padding="2em 1em",
        height="calc(100vh - 60px)",
        overflow_y="auto",
    )
