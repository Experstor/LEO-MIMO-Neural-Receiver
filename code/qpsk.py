"""单位平均符号能量的 Gray QPSK 映射和软解调。"""

import numpy as np


def modulate(bits):
    """将形状 (..., 2) 的二进制数组映射为复数符号，第 1、2 位分别控制 I、Q。"""
    bits = np.asarray(bits)
    if bits.ndim == 0 or bits.shape[-1] != 2:
        raise ValueError("QPSK 要求最后一维包含两个比特")
    if not np.all((bits == 0) | (bits == 1)):
        raise ValueError("QPSK 输入只能包含 0 和 1")

    # 转成浮点再做减法，避免 uint8 类型的 1 - 2 回绕。
    signs = 1.0 - 2.0 * bits
    return (signs[..., 0] + 1j * signs[..., 1]) / np.sqrt(2.0)


def soft_demodulate(symbols, noise_power):
    """计算单位增益 AWGN 下的比特 LLR，输出形状为 symbols.shape + (2,)。

    noise_power 是正的复噪声功率 E[|w|²]，I、Q 各占一半。
    LLR 采用 log(P(bit=1|y) / P(bit=0|y))，正值对应比特 1。
    """
    if not np.isfinite(noise_power) or noise_power <= 0:
        raise ValueError("软解调需要有限且为正的噪声功率")

    symbols = np.asarray(symbols)
    coordinates = np.stack((symbols.real, symbols.imag), axis=-1)
    return (-2.0 * np.sqrt(2.0) / noise_power) * coordinates
