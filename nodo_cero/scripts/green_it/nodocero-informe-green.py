#!/usr/bin/env python3
"""Nodo Cero - Informe Green IT (Tarea 13).

Lee telemetria.csv y calcula, para cada contenedor no critico:
  - consumo medio de CPU cuando esta en marcha (linea base),
  - horas que ha estado parado,
  - horas de CPU (nucleo) evitadas = CPU media en marcha x horas parado,
  - kWh, euros y kg de CO2e estimados.

El precio del kWh y el factor de emision son OBLIGATORIOS y deben salir de una fuente citada
(factura o PVPC del dia; factor de emision de REE/CNMC del ano). La potencia por nucleo por
defecto (27 W = 54 W de TDP del Pentium G5400 / 2 nucleos) es una cota superior estimada.

Uso:
  nodocero-informe-green.py --precio 0.15 --factor 0.10 [--w-nucleo 27] [--csv ruta] [--salida informe.csv]
"""
import argparse
import csv
import sys
from collections import defaultdict
from datetime import datetime

NO_CRITICOS_POR_DEFECTO = "/etc/nodocero/no_criticos.conf"


def leer_no_criticos(ruta):
    try:
        with open(ruta, encoding="utf-8") as f:
            return [l.strip() for l in f if l.strip() and not l.lstrip().startswith("#")]
    except FileNotFoundError:
        return ["nc-nextcloud", "nc-grafana"]


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--csv", default="/var/log/nodocero/telemetria.csv")
    p.add_argument("--no-criticos", default=NO_CRITICOS_POR_DEFECTO)
    p.add_argument("--intervalo-min", type=float, default=5.0, help="minutos entre muestras")
    p.add_argument("--w-nucleo", type=float, default=27.0, help="W por nucleo al 100%% (estimacion)")
    p.add_argument("--precio", type=float, required=True, help="EUR/kWh (fuente citada)")
    p.add_argument("--factor", type=float, required=True, help="kg CO2e/kWh (fuente citada)")
    p.add_argument("--salida", help="guardar resultados en CSV")
    a = p.parse_args()

    no_criticos = set(leer_no_criticos(a.no_criticos))
    h_muestra = a.intervalo_min / 60.0

    cpu_marcha = defaultdict(list)
    mem_marcha = defaultdict(list)
    muestras_parado = defaultdict(int)
    fechas = []

    with open(a.csv, encoding="utf-8") as f:
        for fila in csv.DictReader(f):
            c = fila["contenedor"]
            fechas.append(fila["fecha"])
            if c not in no_criticos:
                continue
            if fila["estado"] == "running":
                cpu_marcha[c].append(float(fila["cpu_pct"] or 0))
                mem_marcha[c].append(float(fila["mem_mib"] or 0))
            else:
                muestras_parado[c] += 1

    if not fechas:
        sys.exit("telemetria.csv no tiene datos todavia.")

    inicio = datetime.strptime(min(fechas), "%Y-%m-%d %H:%M:%S")
    fin = datetime.strptime(max(fechas), "%Y-%m-%d %H:%M:%S")

    resultados = []
    for c in sorted(no_criticos):
        cpu_media = sum(cpu_marcha[c]) / len(cpu_marcha[c]) if cpu_marcha[c] else 0.0
        mem_media = sum(mem_marcha[c]) / len(mem_marcha[c]) if mem_marcha[c] else 0.0
        h_parado = muestras_parado[c] * h_muestra
        h_cpu = cpu_media / 100.0 * h_parado
        kwh = h_cpu * a.w_nucleo / 1000.0
        resultados.append({
            "contenedor": c,
            "muestras_en_marcha": len(cpu_marcha[c]),
            "cpu_media_pct": round(cpu_media, 2),
            "ram_media_mib": round(mem_media, 1),
            "horas_parado": round(h_parado, 2),
            "horas_cpu_evitadas": round(h_cpu, 4),
            "kwh_evitados": round(kwh, 5),
            "eur_evitados": round(kwh * a.precio, 5),
            "kg_co2e_evitados": round(kwh * a.factor, 5),
        })

    print(f"Periodo medido: {inicio} -> {fin}")
    print(f"Parametros: {a.w_nucleo} W/nucleo (estimado), {a.precio} EUR/kWh, {a.factor} kg CO2e/kWh\n")
    cab = list(resultados[0].keys())
    print(" | ".join(cab))
    for r in resultados:
        print(" | ".join(str(r[k]) for k in cab))
    tot = {k: round(sum(r[k] for r in resultados), 5) for k in ("horas_cpu_evitadas", "kwh_evitados", "eur_evitados", "kg_co2e_evitados")}
    print("\nTOTAL:", ", ".join(f"{k}={v}" for k, v in tot.items()))
    print("RAM liberada mientras estan parados (media):", round(sum(r["ram_media_mib"] for r in resultados), 1), "MiB")

    if a.salida:
        with open(a.salida, "w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=cab)
            w.writeheader()
            w.writerows(resultados)
        print(f"\nGuardado en {a.salida}")


if __name__ == "__main__":
    main()
