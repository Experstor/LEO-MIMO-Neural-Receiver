"""CP-OFDM 的时频变换。频点顺序与 NumPy FFT 的默认顺序一致。"""

import numpy as np


def modulate(grid, cp_length):
    """将形状 (..., OFDM 符号数, FFT 点数) 的网格变成连续时域采样。"""
    grid = np.asarray(grid)
    fft_size = grid.shape[-1]
    if not 0 <= cp_length <= fft_size:
        raise ValueError("CP 长度必须介于 0 和 FFT 点数之间")

    # 对每个 OFDM 符号做单位化 IFFT，把时域尾部复制到符号首部。
    useful_samples = np.fft.ifft(grid, axis=-1, norm="ortho")
    prefix = useful_samples[..., fft_size - cp_length:]
    symbols_with_cp = np.concatenate((prefix, useful_samples), axis=-1)
    return symbols_with_cp.reshape(*grid.shape[:-2], -1)


def demodulate(waveform, fft_size, cp_length):
    """从已对齐的整帧时域采样去 CP、做单位化 FFT 并恢复网格。"""
    waveform = np.asarray(waveform)
    if fft_size <= 0 or not 0 <= cp_length <= fft_size:
        raise ValueError("FFT 点数或 CP 长度无效")

    samples_per_symbol = fft_size + cp_length
    symbol_count, remainder = divmod(waveform.shape[-1], samples_per_symbol)
    if remainder or symbol_count == 0:
        raise ValueError("接收采样必须包含整数个完整的 OFDM 符号")

    symbols_with_cp = waveform.reshape(*waveform.shape[:-1], symbol_count, samples_per_symbol)
    return np.fft.fft(symbols_with_cp[..., cp_length:], axis=-1, norm="ortho")
