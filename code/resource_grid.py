"""定义子载波和导频位置，将调制符号填入 OFDM 资源网格。"""

import numpy as np


def make_masks(symbol_count, fft_size, active_subcarriers, pilot_symbol_indices):
    """返回数据和导频的布尔掩码，维度均为 [OFDM 符号, FFT 频点]。

    active_subcarriers 使用有符号编号，直流为 0。例如 -1 对应 FFT 数组
    的末尾。pilot_symbol_indices 使用从 0 开始的行号，这些行的所有
    活跃子载波用于前期验证的已知导频。
    """
    subcarriers = np.asarray(active_subcarriers)
    if subcarriers.ndim != 1 or not np.issubdtype(subcarriers.dtype, np.integer):
        raise ValueError("活跃子载波必须是一维整数编号")
    if np.any((subcarriers < -(fft_size // 2)) | (subcarriers >= (fft_size + 1) // 2)):
        raise ValueError("活跃子载波编号超出 FFT 范围")
    pilot_rows = np.asarray(pilot_symbol_indices, dtype=int)
    if np.any((pilot_rows < 0) | (pilot_rows >= symbol_count)):
        raise ValueError("导频符号行号超出资源网格范围")

    active_bins = subcarriers % fft_size
    active_mask = np.zeros((symbol_count, fft_size), dtype=bool)
    active_mask[:, active_bins] = True
    pilot_mask = np.zeros_like(active_mask)
    pilot_mask[pilot_rows] = active_mask[pilot_rows]
    return active_mask & ~pilot_mask, pilot_mask


def build_grid(data_symbols, data_mask, pilot_mask, pilot_symbol):
    """依掩码填入数据和已知导频，空闲频点保持为零。"""
    grid = np.zeros(data_mask.shape, dtype=np.complex128)
    grid[data_mask] = data_symbols
    grid[pilot_mask] = pilot_symbol
    return grid
