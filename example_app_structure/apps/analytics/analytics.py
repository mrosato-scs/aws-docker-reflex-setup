"""
Analytics Application
Data visualization and reporting
"""
import reflex as rx


class AnalyticsState(rx.State):
    """State for analytics app"""
    selected_period: str = "Last 7 Days"
    chart_data: list = [10, 20, 15, 30, 25, 40, 35]

    def change_period(self, period: str):
        """Change the selected time period"""
        self.selected_period = period


def app() -> rx.Component:
    """Analytics app main component"""
    return rx.vstack(
        rx.heading("Analytics & Reports", size="8"),
        rx.text(
            "View detailed analytics and insights",
            size="4",
            color_scheme="gray",
        ),

        # Period selector
        rx.hstack(
            rx.text("Period:", size="3"),
            rx.select(
                ["Last 7 Days", "Last 30 Days", "Last 90 Days", "Last Year"],
                value=AnalyticsState.selected_period,
                on_change=AnalyticsState.change_period,
            ),
            spacing="3",
            margin_top="2em",
        ),

        # Analytics cards
        rx.grid(
            rx.card(
                rx.vstack(
                    rx.heading("Page Views", size="4"),
                    rx.heading("125,432", size="7", color_scheme="blue"),
                    rx.text("+12.5% from last period", size="2", color_scheme="green"),
                    spacing="2",
                    align="start",
                ),
                size="3",
            ),
            rx.card(
                rx.vstack(
                    rx.heading("Unique Visitors", size="4"),
                    rx.heading("45,678", size="7", color_scheme="purple"),
                    rx.text("+8.3% from last period", size="2", color_scheme="green"),
                    spacing="2",
                    align="start",
                ),
                size="3",
            ),
            rx.card(
                rx.vstack(
                    rx.heading("Bounce Rate", size="4"),
                    rx.heading("32.4%", size="7", color_scheme="orange"),
                    rx.text("-2.1% from last period", size="2", color_scheme="green"),
                    spacing="2",
                    align="start",
                ),
                size="3",
            ),
            columns="3",
            spacing="4",
            width="100%",
            margin_top="2em",
        ),

        # Chart placeholder
        rx.card(
            rx.vstack(
                rx.heading("Traffic Overview", size="5"),
                rx.text(
                    "Chart visualization would go here",
                    size="3",
                    color_scheme="gray",
                    height="300px",
                    display="flex",
                    align_items="center",
                    justify_content="center",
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
