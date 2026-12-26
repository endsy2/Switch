"""Checks and cleans every uploaded picture: cars and drivers' documents."""

from io import BytesIO

from PIL import Image, ImageOps, UnidentifiedImageError

MAX_PIXELS = 50_000_000


class InvalidPhoto(Exception):
    pass


def redraw(content: bytes, max_side: int) -> Image.Image:
    """Draw an uploaded picture again, made smaller if it is too big.

    That removes hidden details such as the place it was taken, and anything in the
    upload that isn't really a picture.
    """
    try:
        with Image.open(BytesIO(content), formats=["JPEG", "PNG", "WEBP"]) as original:
            if original.width * original.height > MAX_PIXELS:
                raise InvalidPhoto
            picture = ImageOps.exif_transpose(original).convert("RGBA")
    except (UnidentifiedImageError, OSError, SyntaxError, ValueError) as error:
        raise InvalidPhoto from error
    except Image.DecompressionBombError as error:
        raise InvalidPhoto from error

    picture.thumbnail((max_side, max_side))
    # Put see-through pictures on white instead of black.
    background = Image.new("RGB", picture.size, "white")
    background.paste(picture, mask=picture.getchannel("A"))
    return background
