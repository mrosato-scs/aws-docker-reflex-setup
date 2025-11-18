"""
Dashboard Application
Main dashboard with overview and metrics
"""
import reflex as rx
from shared.state.auth_state import AuthState


class DashboardState(rx.State):
    """State for dashboard app"""
    total_users: int = 1234
    active_sessions: int = 56
    revenue: float = 45678.90

    def refresh_metrics(self):
        """Refresh dashboard metrics"""
        # In production, fetch from database
        self.total_users += 1


def metric_card(title: str, value: str, icon: str, color: str = "blue") -> rx.Component:
    """Reusable metric card component"""
    return rx.card(
        rx.vstack(
            rx.hstack(
                rx.icon(tag=icon, size=24, color_scheme=color),
                rx.text(title, size="3", color_scheme="gray"),
                justify="between",
                width="100%",
            ),
            rx.heading(value, size="8", color_scheme=color),
            spacing="3",
            align="start",
            width="100%",
        ),
        size="3",
        width="100%",
    )


def app() -> rx.Component:
    """Dashboard app main component"""
    return rx.vstack(
        rx.heading("Dashboard Overview", size="8"),
        rx.text(
            f"Welcome back, {AuthState.username}!",
            size="4",
            color_scheme="gray",
        ),

        # Metrics grid
        rx.grid(
            metric_card(
                "Total Users",
                DashboardState.total_users.to_string(),
                "users",
                "blue",
            ),
            metric_card(
                "Active Sessions",
                DashboardState.active_sessions.to_string(),
                "activity",
                "green",
            ),
            metric_card(
                "Revenue",
                f"${DashboardState.revenue.to_string()}",
                "dollar-sign",
                "purple",
            ),
            columns="3",
            spacing="4",
            width="100%",
            margin_top="2em",
        ),

        # Action buttons
        rx.hstack(
            rx.button(
                "Refresh Metrics",
                on_click=DashboardState.refresh_metrics,
                color_scheme="blue",
            ),
            rx.button(
                "Export Data",
                variant="outline",
            ),
            spacing="3",
            margin_top="2em",
        ),

        # Recent activity section
        rx.card(
            rx.vstack(
                rx.heading("Recent Activity", size="5"),
                rx.divider(),
                rx.vstack(
                    *[
                        rx.hstack(
                            rx.icon("check-circle", color_scheme="green"),
                            rx.text(f"Activity {i}", size="3"),
                            rx.spacer(),
                            rx.text("2 min ago", size="2", color_scheme="gray"),
                            width="100%",
                        )
                        for i in range(1, 6)
                    ],
                    spacing="3",
                    width="100%",
                ),
                spacing="3",
                align="start",
                width="100%",
            ),
            size="3",
            width="100%",
            margin_top="2em",
        ),

        spacing="4",
        align="start",
        width="100%",
    )
