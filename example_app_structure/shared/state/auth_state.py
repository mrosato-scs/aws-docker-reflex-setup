"""
Shared Authentication State
Global state for user authentication across all apps
"""
import reflex as rx
import redis
import os


class AuthState(rx.State):
    """
    Global authentication state shared across all apps
    Uses Redis for session persistence across multiple containers
    """

    username: str = "Guest"
    is_authenticated: bool = False
    user_id: str = ""
    email: str = ""

    # Redis connection for shared state
    _redis_client = None

    @property
    def redis_client(self):
        """Lazy load Redis client"""
        if self._redis_client is None:
            redis_url = os.getenv("REDIS_URL", "redis://localhost:6379/0")
            self._redis_client = redis.from_url(redis_url, decode_responses=True)
        return self._redis_client

    def login(self, username: str, password: str):
        """
        Login user and store session in Redis
        In production, validate against database
        """
        # TODO: Validate credentials against database
        # This is a simplified example
        if username and password:
            self.username = username
            self.is_authenticated = True
            self.user_id = f"user_{username}"
            self.email = f"{username}@example.com"

            # Store session in Redis for cross-container persistence
            session_key = f"session:{self.user_id}"
            self.redis_client.hset(
                session_key,
                mapping={
                    "username": self.username,
                    "email": self.email,
                    "authenticated": "true",
                }
            )
            self.redis_client.expire(session_key, 3600 * 24)  # 24 hour expiry

    def logout(self):
        """Logout user and clear session from Redis"""
        if self.user_id:
            session_key = f"session:{self.user_id}"
            self.redis_client.delete(session_key)

        self.username = "Guest"
        self.is_authenticated = False
        self.user_id = ""
        self.email = ""

    def restore_session(self, user_id: str):
        """
        Restore user session from Redis
        Used when user navigates between apps
        """
        session_key = f"session:{user_id}"
        session_data = self.redis_client.hgetall(session_key)

        if session_data and session_data.get("authenticated") == "true":
            self.username = session_data.get("username", "Guest")
            self.email = session_data.get("email", "")
            self.is_authenticated = True
            self.user_id = user_id
