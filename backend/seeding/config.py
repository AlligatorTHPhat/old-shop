"""Validated dataset registry. Keep raw v2 payloads unchanged for frozen hashes."""

import json
import os
import re
from pathlib import Path
from typing import Literal, Self

from pydantic import AwareDatetime, BaseModel, ConfigDict, Field, model_validator

from app.services.index_config import no_duplicates

DATABASE = Path(os.getenv("DATABASE_SRC", Path(__file__).resolve().parents[2] / "database"))


class SeedAsset(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True)
    source: str = Field(min_length=1)
    content_type: Literal["image/jpeg", "image/png", "video/mp4"]
    size_bytes: int = Field(gt=0)
    sha256: str = Field(pattern=r"^[0-9a-f]{64}$")
    provenance: str = Field(min_length=1)


class AssetManifest(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True)
    version: Literal[1]
    images: list[SeedAsset] = Field(min_length=1)
    videos: list[SeedAsset] = Field(default_factory=list)


class SeedProfile(BaseModel):
    model_config = ConfigDict(extra="forbid", strict=True)

    version: Literal[2]
    dataset_id: str = Field(pattern=r"^[a-z][a-z0-9-]{0,63}$")
    random_seed: int
    reference_time: AwareDatetime
    users: int = Field(ge=4, le=10000)
    sellers: int = Field(ge=2)
    products: int = Field(ge=16, le=100000)
    orders: int = Field(ge=0, le=100000)
    recipe: Literal["legacy-v2", "polyglot-v1"] = "legacy-v2"
    asset_manifest: str | None = Field(default=None, pattern=r"^[a-z][a-z0-9-]*\.json$")
    images_per_product: int = Field(default=2, ge=1, le=20)
    videos: int = Field(default=0, ge=0)
    max_scale: int = Field(default=100, ge=1, le=100)

    @model_validator(mode="after")
    def relationships(self) -> Self:
        if self.sellers > self.users - 2 or self.videos > self.products:
            raise ValueError("Sellers must fit customer users; videos must fit products")
        if self.recipe == "polyglot-v1" and not self.asset_manifest:
            raise ValueError("Polyglot recipes require a versioned asset manifest")
        if self.recipe == "legacy-v2" and (self.asset_manifest or self.videos or self.images_per_product != 2):
            raise ValueError("New media scenarios require the polyglot recipe")
        return self


def profiles() -> list[str]:
    return sorted(path.stem for path in (DATABASE / "seeding/datasets").glob("*.json"))


def load_profile(name: str, scale: int = 1) -> tuple[dict, SeedProfile]:
    if not re.fullmatch(r"[a-z][a-z0-9-]{0,63}", name) or name not in profiles():
        raise ValueError("Unknown dataset profile")
    payload = (DATABASE / "seeding/datasets" / f"{name}.json").read_text()
    raw = json.loads(payload, object_pairs_hook=no_duplicates)
    model = SeedProfile.model_validate_json(json.dumps(raw))
    if model.dataset_id != name or type(scale) is not int or not 1 <= scale <= model.max_scale:
        raise ValueError("Dataset identity or scale policy mismatch")
    return raw, model


def assets(profile: SeedProfile) -> tuple[dict, str]:
    import hashlib

    path = DATABASE / "seeding/assets" / profile.asset_manifest
    payload = path.read_bytes()
    manifest = json.loads(payload, object_pairs_hook=no_duplicates)
    validated = AssetManifest.model_validate_json(json.dumps(manifest))
    if profile.videos and not validated.videos:
        raise ValueError("Incomplete asset manifest")
    for entry in [*manifest["images"], *manifest.get("videos", [])]:
        source = (DATABASE / entry["source"]).resolve()
        if Path(entry["source"]).is_absolute() or not source.is_relative_to(DATABASE.resolve()) or not source.is_file():
            raise ValueError("Asset source missing or outside database assets")
        if (
            source.stat().st_size != entry["size_bytes"]
            or hashlib.sha256(source.read_bytes()).hexdigest() != entry["sha256"]
        ):
            raise ValueError("Asset content differs from manifest")
    if any(not entry.content_type.startswith("image/") for entry in validated.images) or any(
        entry.content_type != "video/mp4" for entry in validated.videos
    ):
        raise ValueError("Asset collection and MIME type differ")
    return manifest, hashlib.sha256(payload).hexdigest()
