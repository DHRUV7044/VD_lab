set -e
set -x

rex -dp_comm_string 1,vlsilab-client37.eced.svnit.ac.in,38289 -V -m -pd -I# -tech /tools/cadence/FOUNDRY/analog/180nm/pv/assura/rcx_RF -map p2elayermapfile -N NET -e2 -Ply np_rPOLYterm -rP res.mod -mp mprexasPY6ZP np_rM1term::mt1_cut - rVia1,1,x rPSDcont,1,t rPOLYcont,1,T rNSDcont,1,t - L1T0,1,I

rex -dp_comm_string 2,vlsilab-client37.eced.svnit.ac.in,38289 -V -m -pd -I# -tech /tools/cadence/FOUNDRY/analog/180nm/pv/assura/rcx_RF -map p2elayermapfile -N NET -e2 -Ply np_rPOLYterm -rP res.mod -mp mprexaMotAh8 np_rM2term::mt2_cut - rVia2NoCapInd,1,x rVia1,1,T

rex -dp_comm_string 3,vlsilab-client37.eced.svnit.ac.in,38289 -V -m -pd -I# -tech /tools/cadence/FOUNDRY/analog/180nm/pv/assura/rcx_RF -map p2elayermapfile -N NET -e2 -Ply np_rPOLYterm -rP res.mod -mp mprexaJUBpLm np_rPOLYterm::poly_cut - PMOS_MOS_27_mgvia,1,z NMOS_MOS_21_mgvia,1,z rPOLYcont,1,x

rex -dp_comm_string 4,vlsilab-client37.eced.svnit.ac.in,38289 -V -m -pd -I# -tech /tools/cadence/FOUNDRY/analog/180nm/pv/assura/rcx_RF -map p2elayermapfile -N NET -e2 -Ply np_rPOLYterm -rP res.mod -mp mprexaBKCbBg np_rM3term::mt3_cut - rVia3,1,x rVia2NoCapInd,1,T

rex -dp_comm_string 5,vlsilab-client37.eced.svnit.ac.in,38289 -V -m -pd -I# -tech /tools/cadence/FOUNDRY/analog/180nm/pv/assura/rcx_RF -map p2elayermapfile -N NET -e2 -Ply np_rPOLYterm -rP res.mod -mp mprexa6PLVZm np_rM4term::mt4_cut - rVia3,1,T

rexmerge -V -N NET -n mprexaJUBpLm,mprexasPY6ZP,mprexaMotAh8,mprexaBKCbBg,mprexa6PLVZm -b np_rPOLYterm::Rnp_rPOLYterm.dev2,np_rM1term::Rnp_rM1term.dev2,np_rM2term::Rnp_rM2term.dev2,np_rM3term::Rnp_rM3term.dev2,np_rM4term::Rnp_rM4term.dev2 -l ,L1T0,,, np_rPOLYterm.res,np_rM1term.res,np_rM2term.res,np_rM3term.res,np_rM4term.res

