"""第一阶段使用的单位增益链路和复基带 AWGN。"""

import numpy as np


def apply_awgn(waveform, noise_power, rng):
    """加零均值复高斯白噪声，噪声功率按每个复采样点的 E[|w|²] 定义。"""
    if not np.isfinite(noise_power) or noise_power < 0:
        raise ValueError("噪声功率必须有限且非负")
    if noise_power == 0:
        return waveform

    # 实部和虚部独立，用相同方差，分别贡献一半的复噪声功率。
    standard_deviation = np.sqrt(noise_power / 2.0)
    real_noise = rng.standard_normal(waveform.shape)
    imag_noise = rng.standard_normal(waveform.shape)
    return waveform + standard_deviation * (real_noise + 1j * imag_noise)
