"""运行并验证单用户、单天线的一帧无噪声 QPSK–OFDM 收发。"""

import argparse

import numpy as np

import ofdm
import qpsk
from channel import apply_awgn
from resource_grid import build_grid, make_masks


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seed", type=int, default=42, help="随机种子（默认 42）")
    args = parser.parse_args()
    rng = np.random.default_rng(args.seed)

    # 首轮调试配置。负频点和正频点各 24 个，直流和保护频点留空。
    fft_size = 64
    cp_length = 16
    symbol_count = 14
    active_subcarriers = np.r_[np.arange(-24, 0), np.arange(1, 25)]
    pilot_symbol_indices = [2, 11]
    pilot_symbol = 1.0 + 0.0j
    data_mask, pilot_mask = make_masks(
        symbol_count, fft_size, active_subcarriers, pilot_symbol_indices
    )

    # 发射机保存原始比特作为标签，只在数据位置放随机符号。
    tx_bits = rng.integers(0, 2, size=(np.count_nonzero(data_mask), 2), dtype=np.uint8)
    tx_grid = build_grid(qpsk.modulate(tx_bits), data_mask, pilot_mask, pilot_symbol)
    tx_waveform = ofdm.modulate(tx_grid, cp_length)

    # 使用已知帧起点。完整网格的比较同时覆盖数据、导频和空闲频点。
    rx_waveform = apply_awgn(tx_waveform, noise_power=0.0, rng=rng)
    rx_grid = ofdm.demodulate(rx_waveform, fft_size, cp_length)
    np.testing.assert_allclose(rx_grid, tx_grid, rtol=0.0, atol=1e-12)

    # 无噪声自检用单位参考噪声功率给 LLR 定尺度，以有限数值检查判决方向。
    llr = qpsk.soft_demodulate(rx_grid[data_mask], noise_power=1.0)
    rx_bits = llr > 0.0
    np.testing.assert_array_equal(rx_bits, tx_bits)

    max_grid_error = np.max(np.abs(rx_grid - tx_grid))
    print(f"Seed: {args.seed}")
    print(f"Grid: {symbol_count} x {fft_size}, CP: {cp_length} samples")
    print(f"Data REs: {np.count_nonzero(data_mask)}, pilot REs: {np.count_nonzero(pilot_mask)}")
    print(f"Waveform length: {tx_waveform.size} complex samples")
    print(f"Maximum grid error: {max_grid_error:.3e}")
    print(f"Bit errors: {np.count_nonzero(rx_bits != tx_bits)} / {tx_bits.size} (BER = 0)")


if __name__ == "__main__":
    main()
