"""
Settings Application
Application configuration and user preferences
"""
import reflex as rx
from shared.state.auth_state import AuthState


class SettingsState(rx.State):
    """State for settings app"""
    email_notifications: bool = True
    push_notifications: bool = False
    theme: str = "light"
    language: str = "English"

    def toggle_email_notifications(self, checked: bool):
        """Toggle email notifications"""
        self.email_notifications = checked

    def toggle_push_notifications(self, checked: bool):
        """Toggle push notifications"""
        self.push_notifications = checked

    def change_theme(self, theme: str):
        """Change application theme"""
        self.theme = theme

    def save_settings(self):
        """Save settings to database"""
        # In production, save to database
        yield rx.toast.success("Settings saved successfully!")


def app() -> rx.Component:
    """Settings app main component"""
    return rx.vstack(
        rx.heading("Settings", size="8"),
        rx.text(
            "Manage your account and application preferences",
            size="4",
            color_scheme="gray",
        ),

        # Account Settings
        rx.card(
            rx.vstack(
                rx.heading("Account Settings", size="5"),
                rx.divider(),
                rx.vstack(
                    rx.hstack(
                        rx.text("Username:", size="3", width="150px"),
                        rx.input(
                            value=AuthState.username,
                            disabled=True,
                        ),
                        width="100%",
                    ),
                    rx.hstack(
                        rx.text("Email:", size="3", width="150px"),
                        rx.input(
                            value=AuthState.email,
                            placeholder="Enter email",
                        ),
                        width="100%",
                    ),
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

        # Notification Settings
        rx.card(
            rx.vstack(
                rx.heading("Notifications", size="5"),
                rx.divider(),
                rx.vstack(
                    rx.hstack(
                        rx.switch(
                            checked=SettingsState.email_notifications,
                            on_change=SettingsState.toggle_email_notifications,
                        ),
                        rx.vstack(
                            rx.text("Email Notifications", size="3"),
                            rx.text(
                                "Receive email updates about your account",
                                size="2",
                                color_scheme="gray",
                            ),
                            spacing="1",
                            align="start",
                        ),
                        spacing="3",
                        width="100%",
                    ),
                    rx.hstack(
                        rx.switch(
                            checked=SettingsState.push_notifications,
                            on_change=SettingsState.toggle_push_notifications,
                        ),
                        rx.vstack(
                            rx.text("Push Notifications", size="3"),
                            rx.text(
                                "Receive push notifications in browser",
                                size="2",
                                color_scheme="gray",
                            ),
                            spacing="1",
                            align="start",
                        ),
                        spacing="3",
                        width="100%",
                    ),
                    spacing="4",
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

        # Appearance Settings
        rx.card(
            rx.vstack(
                rx.heading("Appearance", size="5"),
                rx.divider(),
                rx.hstack(
                    rx.text("Theme:", size="3", width="150px"),
                    rx.select(
                        ["light", "dark", "auto"],
                        value=SettingsState.theme,
                        on_change=SettingsState.change_theme,
                    ),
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

        # Save button
        rx.button(
            "Save Settings",
            on_click=SettingsState.save_settings,
            size="3",
            color_scheme="blue",
            margin_top="2em",
        ),

        spacing="4",
        align="start",
        width="100%",
    )
