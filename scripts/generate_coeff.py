#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Генератор коэффициентов для ADC Calibration IP Core
Coefficient Generator for ADC Calibration IP Core

Этот скрипт помогает генерировать вектор коэффициентов в правильном формате
для использования в ядре калибровки АЦП.

Формат вектора коэффициентов:
  coeff_vector[1023:0] содержит 32 набора (по одному на канал):
    Канал 31: bits [1023:992]  = {mult[15:0], add[15:0]}
    ...
    Канал 0:  bits [31:0]      = {mult[15:0], add[15:0]}
"""

import struct
import argparse


class CoefficientGenerator:
    """Генератор коэффициентов для калибровки АЦП"""
    
    def __init__(self):
        self.coefficients = {}  # channel -> (mult, add)
        
    def set_identity(self, channel):
        """Установить identity коэффициенты (mult=1.0, add=0)"""
        self.coefficients[channel] = (0x8000, 0x0000)
    
    def set_coefficients(self, channel, mult_float, add_int):
        """
        Установить коэффициенты для канала
        
        Args:
            channel: 0-31 номер канала
            mult_float: мультипликативный коэффициент (0.5 ... ~2.0)
            add_int: аддитивный коэффициент (-4095 ... +4095)
        """
        # Преобразуем float в Q1.15 format
        # Q1.15: представляет числа от -2.0 до +1.99...
        # 0x8000 = 1.0
        # 0x4000 = 0.5
        # 0xC000 = -1.0
        
        if mult_float < 0.5 or mult_float > 2.0:
            raise ValueError(f"mult_float должна быть в диапазоне 0.5...2.0, получено {mult_float}")
        
        # Конвертируем в Q1.15
        mult_q15 = int(mult_float * 32768.0) & 0xFFFF
        
        # Аддитивный коэффициент - просто подписанное целое число
        if add_int < -32768 or add_int > 32767:
            raise ValueError(f"add_int должна быть в диапазоне -32768...32767")
        
        add_signed = add_int & 0xFFFF
        
        self.coefficients[channel] = (mult_q15, add_signed)
    
    def initialize_all_identity(self):
        """Инициализировать все каналы как identity"""
        for i in range(32):
            self.set_identity(i)
    
    def get_verilog_assign(self):
        """Получить Verilog присваивание coeff_vector"""
        self.initialize_all_identity()  # Убедимся что все каналы инициализированы
        
        lines = ["coeff_vector = {"]
        
        # Выводим в обратном порядке (от канала 31 к каналу 0)
        for i in range(31, -1, -1):
            if i in self.coefficients:
                mult, add = self.coefficients[i]
            else:
                mult, add = 0x8000, 0x0000
            
            value = (mult << 16) | add
            if i > 0:
                lines.append(f"    32'h{value:08X},")
            else:
                lines.append(f"    32'h{value:08X}")
        
        lines.append("};")
        return "\n".join(lines)
    
    def get_binary_vector(self):
        """Получить двоичный вектор (1024 бита)"""
        self.initialize_all_identity()
        
        vector = 0
        for i in range(32):
            if i in self.coefficients:
                mult, add = self.coefficients[i]
            else:
                mult, add = 0x8000, 0x0000
            
            pair = (mult << 16) | add
            vector |= (pair << (i * 32))
        
        return vector
    
    def print_summary(self):
        """Вывести сводку коэффициентов"""
        print("Коэффициенты по каналам (Coefficient Summary):")
        print("-" * 70)
        print(f"{'Канал':<8} | {'Mult (Q1.15)':<16} | {'Mult (dec)':<12} | {'Add (dec)':<12}")
        print("-" * 70)
        
        for i in range(32):
            if i in self.coefficients:
                mult, add = self.coefficients[i]
            else:
                mult, add = 0x8000, 0x0000
            
            # Конвертируем обратно в float
            mult_float = mult / 32768.0 if mult < 0x8000 else (mult - 0x10000) / 32768.0 + 2.0
            
            # Конвертируем в подписанное число
            add_signed = add if add < 0x8000 else add - 0x10000
            
            print(f"{i:<8} | 0x{mult:04X} | {mult_float:12.4f} | {add_signed:12d}")
        
        print("-" * 70)


def main():
    parser = argparse.ArgumentParser(
        description="Генератор коэффициентов для ADC Calibration IP Core",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:

  # Создать identity коэффициенты для всех каналов
  python3 generate_coeff.py --identity

  # Установить mult=0.8 для канала 0
  python3 generate_coeff.py --set-coeff 0 0.8 0

  # Несколько коэффициентов
  python3 generate_coeff.py --set-coeff 0 0.8 100 --set-coeff 1 1.2 -50
  
  # Вывести как Verilog
  python3 generate_coeff.py --identity --verilog

  # Вывести сводку
  python3 generate_coeff.py --identity --summary
        """)
    
    parser.add_argument('--identity', action='store_true',
                        help='Инициализировать все каналы как identity (mult=1.0, add=0)')
    
    parser.add_argument('--set-coeff', nargs=3, action='append', metavar=('CHANNEL', 'MULT', 'ADD'),
                        help='Установить коэффициенты для канала (mult: 0.5..2.0, add: -4095..4095)')
    
    parser.add_argument('--verilog', action='store_true',
                        help='Вывести как Verilog присваивание')
    
    parser.add_argument('--summary', action='store_true',
                        help='Вывести сводку коэффициентов')
    
    parser.add_argument('--binary', action='store_true',
                        help='Вывести как двоичное число (1024 бита)')
    
    args = parser.parse_args()
    
    gen = CoefficientGenerator()
    
    # Инициализируем identity если требуется
    if args.identity:
        gen.initialize_all_identity()
    
    # Устанавливаем дополнительные коэффициенты если указаны
    if args.set_coeff:
        for channel_str, mult_str, add_str in args.set_coeff:
            try:
                channel = int(channel_str)
                mult = float(mult_str)
                add = int(add_str)
                gen.set_coefficients(channel, mult, add)
            except ValueError as e:
                print(f"Ошибка: {e}")
                return 1
    
    # Вывод результатов
    if args.verilog:
        print("// Verilog коэффициенты:")
        print(gen.get_verilog_assign())
    elif args.binary:
        vector = gen.get_binary_vector()
        print(f"// 1024-битный вектор коэффициентов:")
        print(f"// Двоичное: {bin(vector)}")
        print(f"// Шестнадцатеричное: 0x{vector:0256X}")
    elif args.summary:
        gen.print_summary()
    else:
        # По умолчанию выводим Verilog формат
        print(gen.get_verilog_assign())
    
    return 0


if __name__ == '__main__':
    exit(main())
