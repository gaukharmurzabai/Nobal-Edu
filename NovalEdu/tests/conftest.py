import sys
from unittest.mock import MagicMock

# Mock magic module before any app imports due to windows libmagic issues
sys.modules["magic"] = MagicMock()

import pytest
import pytest_asyncio
import redis.asyncio as aioredis
from httpx import AsyncClient, ASGITransport
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine
from sqlalchemy.pool import NullPool
from collections.abc import AsyncGenerator

from app.config import settings
from app.database import Base, get_db
from app.main import app

# Override database URL to use isolated test database
db_name = settings.database_url.rsplit("/", 1)[-1]
TEST_DATABASE_URL = settings.database_url.rsplit("/", 1)[0] + f"/{db_name}_test"

admin_url = settings.database_url.rsplit("/", 1)[0] + "/postgres"
admin_engine = create_async_engine(admin_url, isolation_level="AUTOCOMMIT", poolclass=NullPool)

engine_test = create_async_engine(TEST_DATABASE_URL, echo=False, poolclass=NullPool)
TestingSessionLocal = async_sessionmaker(
    engine_test, class_=AsyncSession, expire_on_commit=False
)


async def _ensure_test_database() -> None:
    """Create educonductor_test if missing (idempotent)."""
    async with admin_engine.connect() as conn:
        exists = await conn.scalar(
            text("SELECT 1 FROM pg_database WHERE datname = :name"),
            {"name": f"{db_name}_test"},
        )
        if not exists:
            await conn.execute(text(f'CREATE DATABASE "{db_name}_test"'))


@pytest.fixture(scope="session")
def anyio_backend():
    return "asyncio"


@pytest_asyncio.fixture(scope="session", autouse=True)
async def setup_test_db():
    """Create test database and tables before tests, drop tables after."""
    await _ensure_test_database()

    async with engine_test.begin() as conn:
        await conn.run_sync(Base.metadata.drop_all)
        await conn.run_sync(Base.metadata.create_all)

    yield

    async with engine_test.begin() as conn:
        await conn.run_sync(Base.metadata.drop_all)
    await engine_test.dispose()
    await admin_engine.dispose()


@pytest_asyncio.fixture
async def db_session() -> AsyncGenerator[AsyncSession, None]:
    """Provides a transactional scope around each test."""
    async with TestingSessionLocal() as session:
        yield session
        await session.rollback()


@pytest_asyncio.fixture
async def async_client(db_session: AsyncSession) -> AsyncGenerator[AsyncClient, None]:
    """Test client that uses the overridden db session."""

    async def override_get_db():
        yield db_session

    app.dependency_overrides[get_db] = override_get_db

    # Manually setup redis for tests since ASGITransport doesn't trigger lifespan
    app.state.redis = aioredis.from_url(settings.redis_url, decode_responses=True)

    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        yield client

    app.dependency_overrides.clear()
    await app.state.redis.aclose()
