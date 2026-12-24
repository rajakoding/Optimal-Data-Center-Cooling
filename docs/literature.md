# 📚 Literature Review — Optimal Data Center Cooling

> Status: **pending team review**. Every number is tagged:
> **[S]** read from the cited source, **[D]** derived by us from sourced numbers
> (the calculation is shown), **[A]** team assumption.
> The sources were collected with AI assistance, see `genai-log.md`.

## Research Questions

### 1. Heat loads and power densities

- Average modal rack density, excluding racks of 30 kW and above, was 7.5 kW in 2025 (6.8 kW in 2024). **[S, 4]**
- Server power against CPU utilization `u` fits `P_idle + (P_busy - P_idle)(2u - u^r)` better than a straight line, with `r = 1.4` for the machines studied. **[S, 1]**
- In those machines, idle power was never below about 50 % of actual peak. **[S, 1]** The study is from 2007, so newer servers may idle lower.
- One enterprise server (two SPARC T3 CPUs) peaked at about 705 to 722 W. **[S, 2]**

### 2. Heat that depends on temperature

- Leakage power grows exponentially with CPU temperature: `P_leak = C + k2 * exp(k3 * T)` with `k2 = 0.3231`, `k3 = 0.04749`, `T` in °C, and active power `k1 * U` with `k1 = 0.4452`, `U` in percent. Reported fitting error 2.243 W. **[S, 2]**
- The same study targets a maximum operating temperature of 75 °C for reliability (critical threshold 90 °C). **[S, 2]**
- Limitation: one air-cooled server model. Using it for liquid cold plates is an assumption. **[A]**

### 3. Cooling architectures and temperature ranges

- ASHRAE liquid cooling classes are named by their maximum facility water temperature: W17, W27, W32, W40, W45, W+ (5th edition). **[S, 5]**
- The 2011 edition gave facility supply water ranges of 2–17, 2–27, 2–32, 2–45 and above 45 °C for W1 to W5. **[S, 6]**
- A review of data center cooling states that almost half of data center electricity is used for cooling the electronics, and examines ways to recover the low-grade waste heat, with absorption cooling and organic Rankine cycles among the promising ones. **[S, 9, abstract only]**
- A CFD study of air cooling found that row-based and rack-based layouts reduce cooling power by as much as 29 % compared with room-based cooling, and an enclosure by a further 18 %. It puts IT cooling at almost 30 % of data center power. **[S, 10, abstract only]**
- A simulation study of a server room cooling system is listed in the project description. Only its title, authors and venue could be confirmed; its content was **not read**. **[11]**
- The ASHRAE recommended **air** inlet range has not been verified from a source here. It is not needed for the liquid design.

### 4. Energy efficiency metric

- Industry weighted average annual PUE was 1.54 in 2025. **[S, 4]**
- This project measures only server and cooling power, so it reports a **partial PUE**: `(E_IT + E_cooling) / E_IT`. It is not directly comparable with the facility PUE above.

### 5. Carbon footprint

- `CO2 (kg) = energy (kWh) * grid carbon intensity (kg CO2/kWh)`.
- Indonesia: 680.25 g CO2/kWh (underlying data year 2024). **[S, 7]**

### 6. Control strategies

- Google tested model predictive control (MPC) with a learned linear model against local PID controllers in a production data center. Under matched operating conditions the average control cost (fan power and water use) was 116.7 versus 142.2 (in % data units), about 18 % lower by our calculation. PID was cheaper at low water temperature and low server load. **[S, 3]**
- That system is air handlers with chilled water, not the loop used here, so the figure is not a target for this project.

## Cooling architecture

Liquid loop: **server cold plates → pump → dry cooler → trim chiller → server cold plates.**

Why:
- Fits the Simscape Fluids thermal liquid domain.
- Monthly mean air temperature in Jakarta is 26.8 to 28.0 °C **[S, 8]**, close to the W32 limit once heat exchanger temperature differences are added. A dry cooler alone is unlikely to hold the supply temperature on warm afternoons, so there is a real control decision between free cooling and the chiller.

## Equipment performance

### Chiller

- Air-cooled chillers below 150 tons must reach a full-load EER of at least 10.100 (COP 2.96) under ASHRAE 90.1-2013, Path A. **[S, 12]**
- The standard rating point is 44 °F (6.7 °C) leaving chilled water and 95 °F (35 °C) entering air. **[S, 13]**
- The model computes `COP = f * T_evap / (T_cond - T_evap)`, with `T_cond` = ambient + 15 K and `T_evap` = supply − 5 K. **[A]** At the rating point this is `f * 274.85 / 48.3`, so COP 2.96 needs `f = 0.52`. **[D]**
- So the modelled chiller is a **minimum-standard** machine at the rating point.
- With warm water the temperature lift becomes small and the formula would give an unrealistically high COP. The lift is therefore held at 20 K or more, which limits the COP to about 7.8. **[A]**

### Dry cooler

- The minimum performance of an axial-fan dry cooler is 4.5 gpm of water per fan horsepower, cooling from 115 to 105 °F with 95 °F air. **[S, 14]** This is about 8.7 W of heat per W of fan. **[D]**
- The model's dry cooler reaches about 15 W per W at these water temperatures (9.5 kW/K over a mean difference of about 8 K, 5 kW fan). **[D]** It is about 1.7 times better than the minimum, which favours free cooling. The sensitivity analysis repeats the comparison with double fan power.

### Pump

- Pump power follows from the design head (25 m), flow (4.5 l/s), 75 % pump efficiency and 90 % motor efficiency. **[A]** All controllers run it at full speed after tuning, so it does not affect the comparison.

## Weather

- Jakarta Soekarno-Hatta (station 96749), mean daily maximum and minimum temperature: 32.4 and 23.9 °C in 2018, 32.3 and 24.3 °C in 2016. **[S, 15]** The mean daily range is about 8 K, which supports the ±4 K swing used in the scenarios. **[D]**
- Mean relative humidity was 74.1 % in 2018 and 81.5 % in 2016 at a mean temperature of about 28 °C. **[S, 15]** The corresponding dew point is about 23 to 24.5 °C (Magnus formula). **[D]** The 25 °C minimum supply temperature is 0.5 to 2 K above it. Humid hours can be higher than this annual figure, so a real installation should measure the dew point.
- The highest temperatures recorded in those two years were 36.0 and 35.2 °C. **[S, 15]** The heat wave scenario peaks at 35.5 °C.

## Design parameters

| Parameter | Value | Type and source |
|---|---|---|
| Site | Jakarta, Indonesia | [A] |
| Servers | 200 | [A] |
| Server peak power | 720 W (144 kW total) | [S, 2] |
| Server idle power | 360 W (50 % of peak) | [S, 1] |
| Utilization shape `r` | 1.4 | [S, 1] |
| Leakage coefficients | `k2 = 0.3231` W, `k3 = 0.04749` 1/°C | [S, 2] |
| Leakage reference temperature | 61 °C (server temperature in the source's default peak tests) | [S, 2] |
| Maximum server (CPU) temperature | 75 °C | [S, 2] |
| Maximum coolant supply temperature | 32 °C (W32) | [S, 5] |
| Minimum coolant supply temperature | 25 °C, to stay above the dew point | [A], checked against [15] |
| Mean outdoor temperature | 27.5 °C (mean of monthly normals) | [S, 8] |
| Daily outdoor swing | ±4 K | [D, 15] |
| Grid carbon intensity | 0.680 kg CO2/kWh | [S, 7] |
| Chiller Carnot fraction | 0.52 | [D, 12, 13] |
| Chiller minimum temperature lift | 20 K | [A] |
| Dry cooler fan power | 5 kW at full speed, cubic law | [A], compared with [14] |

## Limits of this review

- References 9 and 10 were read as abstracts only, reference 11 not at all. The team should read the full texts through a university library.
- Reference 13 is a copy of a manufacturer manual that quotes the rating standard. The standard itself was not read.
- No manufacturer performance map of a chiller, dry cooler or pump is used, so part-load behaviour is idealised.

## References

1. X. Fan, W.-D. Weber, L. A. Barroso, "Power provisioning for a warehouse-sized computer", ISCA 2007. https://www.barroso.org/publications/PowerProvisioning.pdf
2. M. Zapater, J. L. Ayala, J. M. Moya, K. Vaidyanathan, K. Gross, A. K. Coskun, "Leakage and temperature aware server control for improving energy efficiency in data centers", DATE 2013. https://www.bu.edu/peaclab/files/2014/03/zapater_DATE13.pdf
3. N. Lazic et al., "Data center cooling using model-predictive control", NeurIPS 2018. https://papers.neurips.cc/paper_files/paper/2018/file/059fdcd96baeb75112f09fa1dcc740cc-Paper.pdf
4. Uptime Institute, "Global Data Center Survey 2025". https://datacenter.uptimeinstitute.com/rs/711-RIA-145/images/2025.Annual.Survey.Report.pdf
5. Upsite, "Major changes to ASHRAE's fifth edition of thermal guidelines, part 3" (secondary source). https://www.upsite.com/blog/major-changes-to-ashraes-fifth-edition-of-thermal-guidelines-part-3-liquid-cooling-chapter-updates/
6. ASHRAE Thermal Guidelines slides, SVLG 2015, hosted by LBNL. https://datacenters.lbl.gov/sites/default/files/ASHRAE%20Thermal%20Guidelines_%20SVLG%202015.pdf
7. Our World in Data, carbon intensity of electricity, Indonesia. https://ourworldindata.org/grapher/carbon-intensity-electricity?country=~IDN
8. Japan Meteorological Agency, monthly climate normals, Jakarta/Soekarno-Hatta (station 96749). https://ds.data.jma.go.jp/gmd/tcc/tcc/products/climate/normal/parts/NrmMonth_e.php?stn=96749
9. K. Ebrahimi, G. F. Jones, A. S. Fleischer, "A review of data center cooling technology, operating conditions and the corresponding low-grade waste heat recovery opportunities", Renewable and Sustainable Energy Reviews 31, 2014, 622–638. https://ideas.repec.org/a/eee/rensus/v31y2014icp622-638.html
10. H. Moazamigoodarzi, P. J. Tsai, S. Pal, S. Ghosh, I. K. Puri, "Influence of cooling architecture on data center power consumption", Energy 183, 2019, 525–535. https://ideas.repec.org/a/eee/energy/v183y2019icp525-535.html
11. A. Mousavi, V. Vyatkin, Y. Berezovskaya, X. Zhang, "Towards energy smart data centers: Simulation of server room cooling system", IEEE ETFA 2015. https://doi.org/10.1109/ETFA.2015.7301573
12. ANSI/ASHRAE/IES Standard 90.1-2013, Table 6.8.1-3, as reproduced by the Georgia Department of Community Affairs. https://dca.georgia.gov/document/fact-sheets/energy-efficiency-tables-ashrae/download
13. Trane, "Chiller System Design and Control", SYS-APM001-EN (copy). https://audio.manualsonline.com/manuals/mfg/trane/sysapm001en.html?p=34
14. Washington Administrative Code 51-11C-403327, Table C403.3.2(7), which reproduces ASHRAE 90.1 Table 6.8.1-7. It prints the air condition as wet-bulb; the value used here does not depend on it. https://lawfilesext.leg.wa.gov/Law/WAC/WAC%20%2051%20%20TITLE/WAC%20%2051%20-%2011C%20CHAPTER/WAC%20%2051%20-%2011C-403327.htm
15. Tutiempo, climate data for Jakarta Soekarno-Hatta (WMO 967490), 2016 and 2018, based on NOAA station data. https://fr.tutiempo.net/climat/2018/ws-967490.html and https://fr.tutiempo.net/climat/2016/ws-967490.html
