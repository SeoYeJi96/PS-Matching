/* Adapted from "PS match code.sas" (SeoYeJi96/PS-Matching).
   Original read a local CSV of subject-level metabolic-syndrome / genotype
   data via PROC IMPORT and wrote results back out via PROC EXPORT to a
   local OneDrive path. Neither the input CSV nor its contents are present
   in the repo (it lives only on the original author's machine), so this
   bundle substitutes a small synthetic dataset built inline with the same
   column shape (SEX, AGE, metS, the five metS_* component flags, the
   Fiberx exposure group, and the two SNP genotype columns rs651821 /
   rs662799) so the PROC LOGISTIC / PROC PSMATCH / PROC LOGISTIC pipeline
   below exercises the same logic as the original on realistic values.
   All PROC steps, options, and variable roles are unchanged from source. */

data DB;
  input id sex age metS metS_WC metS_TG metS_HDL metS_BP metS_GLU Fiberx rs651821 rs662799;
  datalines;
1 1 31 1 1 1 1 0 0 1 2 1
2 1 31 1 1 1 1 1 0 0 2 1
3 1 58 0 0 1 0 0 1 1 0 0
4 2 36 1 1 1 1 1 1 0 1 2
5 1 54 0 1 0 0 0 0 0 2 0
6 1 44 0 0 0 0 1 0 1 1 0
7 2 52 0 0 0 0 1 0 0 2 2
8 1 40 0 1 0 0 0 0 1 0 0
9 1 50 1 1 1 0 0 1 1 2 1
10 2 59 1 1 1 0 1 0 0 2 1
11 2 44 1 1 1 1 1 0 0 2 1
12 1 54 0 0 0 1 0 0 1 2 2
13 1 64 1 0 1 1 1 1 1 2 2
14 2 62 1 1 1 0 0 1 0 0 0
15 2 40 1 1 1 1 1 0 0 1 0
16 1 45 1 1 1 1 0 0 0 0 2
17 2 65 1 1 0 1 1 1 0 2 2
18 1 49 0 0 0 1 0 1 1 0 0
19 2 31 1 1 1 0 1 1 0 0 1
20 1 62 1 1 1 1 0 0 0 2 1
21 1 60 1 1 1 1 1 0 1 2 0
22 1 33 0 0 0 1 1 0 1 0 1
23 1 47 0 1 0 1 0 0 1 0 2
24 1 35 1 1 1 1 1 1 0 1 0
25 2 46 0 1 0 0 0 0 1 1 0
26 1 48 1 0 1 1 0 1 0 2 1
27 1 33 1 0 1 1 0 1 0 2 0
28 1 35 0 0 0 1 1 0 1 1 0
29 2 55 1 0 1 1 0 1 0 1 2
30 1 34 1 1 1 1 1 1 0 1 0
31 2 64 0 0 0 0 1 0 1 1 2
32 1 38 1 1 1 0 1 0 1 2 1
33 1 46 0 1 0 1 0 0 1 0 0
34 2 38 0 1 0 0 0 1 1 2 0
35 1 53 1 1 1 1 0 0 0 0 1
36 1 45 0 1 1 0 0 0 0 0 0
37 1 56 0 1 0 0 1 0 0 2 0
38 2 40 1 1 1 1 1 0 0 1 1
39 1 44 1 0 1 1 1 0 0 1 2
40 2 64 0 0 1 0 1 0 1 1 0
;
run;

proc print data=DB (obs=10);
run;

proc univariate data=DB;
var metS;
run;

/* 식이섬유소 섭취와 유전자형태에 따른 대사증후군 연관 파악 */
/* Association between dietary fiber intake, genotype, and metabolic syndrome */
proc LOGISTIC data = DB;
class rs651821 rs662799 Fiberx;
model metS = Fiberx rs651821 rs662799;
run;

/* 식이섬유에 영향을 주는 혼란변수에 대한 match */
/* Match on confounders affecting dietary fiber */
proc psmatch data=DB;
class SEX metS_WC metS_TG metS_HDL metS_BP metS_GLU Fiberx;
psmodel Fiberx(Treated='1') = SEX AGE metS_WC metS_TG metS_HDL metS_BP metS_GLU ;
match method= greedy stat=lps caliper=0.1;
assess lps var=(SEX AGE metS_WC metS_TG metS_HDL metS_BP metS_GLU ) /varinfo weight=none plots=(boxplot barchart);
output out(obs=match)=out1 lps=_Lps matchid=_MatchID;
run;

/* 식이섬유에 영향을 주는 혼란변수로 다시 match */
/* Re-match with the subset of confounders significant for dietary fiber */
proc psmatch data=DB;
class SEX metS_WC metS_TG metS_HDL metS_GLU Fiberx;
psmodel Fiberx(Treated='1') = SEX metS_WC metS_HDL metS_GLU ;
match method= greedy stat=lps caliper=0.1;
assess lps var=(SEX metS_WC metS_HDL metS_GLU ) /varinfo weight=none plots=(boxplot barchart);
output out(obs=match)=out1 lps=_Lps matchid=_MatchID;
run;

/* match된 결과로 다시 logistic 회귀분석 시행 */
/* Re-run logistic regression on the matched result */
proc LOGISTIC data = out1;
class Fiberx rs651821 rs662799;
model metS= Fiberx rs651821 rs662799;
run;

proc export data=out1 outfile='./out1.csv'
DBMS=CSV replace;
run;
