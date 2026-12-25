from kitty.fast_data_types import (
    Screen,
    get_boss,
    get_options,
    split_into_graphemes,
    wcswidth,
)
from kitty.tab_bar import DrawData, ExtraData, TabBarData, as_rgb
from kitty.utils import color_as_int


MAX_VISIBLE_TABS = 9
MAX_TAB_CONTENT_WIDTH = 40
TRUNCATION_MARKER = "..."
options = get_options()
ACTIVE_BACKGROUND = as_rgb(color_as_int(options.active_tab_background))
ACTIVE_FOREGROUND = as_rgb(color_as_int(options.active_tab_foreground))
INACTIVE_BACKGROUND = as_rgb(color_as_int(options.inactive_tab_background))
INACTIVE_FOREGROUND = as_rgb(color_as_int(options.inactive_tab_foreground))
NUMBER_COLOR = as_rgb(color_as_int(options.color5 or "#B568F2"))

_layout_tabs: dict[int, list[tuple[str, bool]]] = {}
_visible_ranges: dict[int, tuple[int, int]] = {}
_visible_widths: dict[int, tuple[int, ...]] = {}


def _tab_width(index: int, title: str) -> int:
    return len(str(index)) + wcswidth(title) + 3


def _visible_tab_width_limit(columns: int, tab_count: int) -> int:
    return min(MAX_TAB_CONTENT_WIDTH, max(1, columns // tab_count))


def _viewport_width(
    tabs: list[tuple[str, bool]], start: int, end: int, columns: int
) -> int:
    # Measure truncated labels against their share of the available columns.
    max_tab_width = _visible_tab_width_limit(columns, end - start + 1)
    return sum(
        min(_tab_width(index + 1, tabs[index][0]), max_tab_width)
        for index in range(start, end + 1)
    )


def _truncate_to_width(text: str, width: int, suffix: str = "") -> str:
    if width <= 0:
        return ""
    if wcswidth(text) <= width:
        return text

    suffix_width = wcswidth(suffix)
    if suffix_width > width:
        suffix = ""
        suffix_width = 0

    result: list[str] = []
    used_width = 0
    for grapheme in split_into_graphemes(text):
        grapheme_width = wcswidth(grapheme)
        if grapheme_width < 0 or used_width + grapheme_width > width - suffix_width:
            break
        result.append(grapheme)
        used_width += grapheme_width
    return "".join(result) + suffix


def _choose_viewport(
    tabs: list[tuple[str, bool]], columns: int
) -> tuple[int, int]:
    count = len(tabs)
    if not count:
        return 0, -1

    active = next(
        (i for i, (_, is_active) in enumerate(tabs) if is_active),
        0,
    )
    max_visible = min(MAX_VISIBLE_TABS, count, max(1, columns))

    for visible_count in range(max_visible, 0, -1):
        min_start = max(0, active - visible_count + 1)
        max_start = min(active, count - visible_count)
        preferred_start = min(
            max(0, active - visible_count // 2),
            count - visible_count,
        )
        starts = sorted(
            range(min_start, max_start + 1),
            key=lambda start: (abs(start - preferred_start), start),
        )
        for start in starts:
            end = start + visible_count - 1
            if _viewport_width(tabs, start, end, columns) <= columns:
                return start, end

    return active, active


def _set_viewport(
    os_window_id: int,
    viewport: tuple[int, int],
    tabs: list[tuple[str, bool]],
    columns: int,
) -> None:
    start, end = viewport
    max_tab_width = _visible_tab_width_limit(columns, end - start + 1)
    natural_widths = tuple(
        min(_tab_width(index + 1, tabs[index][0]), max_tab_width)
        for index in range(start, end + 1)
    )
    remaining = columns - sum(natural_widths)
    if not natural_widths:
        widths = ()
    elif remaining < 0:
        widths = (columns,)
    else:
        extra, remainder = divmod(remaining, len(natural_widths))
        widths = tuple(
            width + extra + (offset < remainder)
            for offset, width in enumerate(natural_widths)
        )
    changed = (
        viewport != _visible_ranges.get(os_window_id, (0, -1))
        or widths != _visible_widths.get(os_window_id, ())
    )
    boss = get_boss()
    if boss is not None:
        state_ids = set(_layout_tabs) | set(_visible_ranges) | set(_visible_widths)
        for stale_id in state_ids - boss.os_window_map.keys():
            _layout_tabs.pop(stale_id, None)
            _visible_ranges.pop(stale_id, None)
            _visible_widths.pop(stale_id, None)
    if not changed:
        return
    _visible_ranges[os_window_id] = viewport
    _visible_widths[os_window_id] = widths
    manager = boss.os_window_map.get(os_window_id) if boss is not None else None
    if manager is not None:
        manager.mark_tab_bar_dirty()


def draw_tab(
    draw_data: DrawData,
    screen: Screen,
    tab: TabBarData,
    before: int,
    max_tab_length: int,
    index: int,
    is_last: bool,
    extra_data: ExtraData,
) -> int:
    del max_tab_length
    os_window_id = draw_data.os_window_id
    tab_index = index - 1
    if extra_data.for_layout:
        if tab_index == 0:
            _layout_tabs[os_window_id] = []
        tabs = _layout_tabs.setdefault(os_window_id, [])
        tabs.append((tab.title, tab.is_active))
        if is_last:
            _set_viewport(
                os_window_id,
                _choose_viewport(tabs, screen.columns),
                tabs,
                screen.columns,
            )
            _layout_tabs.pop(os_window_id, None)

        start, end = _visible_ranges.get(os_window_id, (0, -1))
        if not start <= tab_index <= end:
            screen.cursor.x = before
            return before
        width = _visible_widths[os_window_id][tab_index - start]
        screen.cursor.x = before + width
        return screen.cursor.x

    start, end = _visible_ranges.get(os_window_id, (0, -1))
    if not start <= tab_index <= end:
        return before

    cursor = screen.cursor
    cursor.bold = cursor.italic = cursor.dim = False
    cursor.bg = ACTIVE_BACKGROUND if tab.is_active else INACTIVE_BACKGROUND
    width = _visible_widths[os_window_id][tab_index - start]
    number = f" {index} "
    title = f"{tab.title} "
    content_width = min(width, MAX_TAB_CONTENT_WIDTH)
    if wcswidth(number) + wcswidth(title) > content_width:
        number = _truncate_to_width(number, content_width)
        title_width = content_width - wcswidth(number)
        title = _truncate_to_width(title, title_width, TRUNCATION_MARKER)

    padding = width - wcswidth(number) - wcswidth(title)
    left_padding = padding // 2
    if left_padding:
        screen.draw(" " * left_padding)
    cursor.fg = NUMBER_COLOR
    if number:
        screen.draw(number)
    cursor.fg = ACTIVE_FOREGROUND if tab.is_active else INACTIVE_FOREGROUND
    if title:
        screen.draw(title)
    right_padding = padding - left_padding
    if right_padding:
        screen.draw(" " * right_padding)
    cursor.bg = cursor.fg = 0
    cursor.bold = cursor.italic = cursor.dim = False
    return cursor.x
