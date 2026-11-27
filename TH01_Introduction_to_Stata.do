
* =======================================================================
* TH01 - INTRODUCTION TO STATA
* Course: STATA and Python Programming for Data Science
* Main dataset: auto.dta
*
* GROUP MEMBERS:
* Member 1: Nguyễn Thị Chinh
* Member 2: Nguyễn Thị Thu Thảo
* Member 3: Bùi Thị Mạnh Quỳnh
* Member 4: Châu Phương Uyên
*
* =======================================================================

version 16.0
clear all
set more off

capture mkdir "output"
capture log close _all
log using "output/TH01_session.log", text replace


* =======================================================================
* DATA PREPARATION
* =======================================================================

* -----------------------------------------------------------------------
* LESSON 1. Interface, syntax and help
* -----------------------------------------------------------------------

display "Hello, STATA!"
about
pwd

* Interactive commands:
* doedit
* help summarize

* Analysis:
* Do-file giúp lưu trữ và tổ chức các câu lệnh có hệ thống, đảm bảo khả năng tái lập kết quả phân tích. Người dùng có thể dễ dàng kiểm tra, chỉnh sửa, phát hiện lỗi và chạy lại toàn bộ quy trình mà không cần nhập lại từng lệnh. Ngoài ra, Do-file giúp chia sẻ mã nguồn và làm việc nhóm hiệu quả.


* -----------------------------------------------------------------------
* LESSON 2. Project management and session log
* -----------------------------------------------------------------------

* The output directory and session log were initialized above.
* Relative paths are resolved against the current working directory.

pwd
dir


* -----------------------------------------------------------------------
* LESSON 3. Load, inspect and save data
* -----------------------------------------------------------------------

sysuse auto, clear

describe
count

assert _N == 74

list make price mpg foreign in 1/10, clean

* Interactive inspection:
* browse make price mpg foreign

save "output/auto_original.dta", replace

export delimited using "output/auto_original.csv", replace

* Analysis:
* Keep the original data unchanged to enable recovery and auditing.
* DTA preserves Stata metadata, variable labels and value labels.
* CSV is more portable but does not preserve all metadata.


* -----------------------------------------------------------------------
* LESSON 4. Data discovery and data quality
* -----------------------------------------------------------------------

describe price mpg weight foreign

codebook price foreign

summarize price mpg weight

summarize price, detail

tabulate foreign

misstable summarize

* Analysis:
* The mean is sensitive to extreme values.
* The median is more robust when the distribution is skewed.


* -----------------------------------------------------------------------
* LESSON 5. Conditions and logical operators
* -----------------------------------------------------------------------

* First five observations
list make price mpg in 1/5, clean

* Last five observations
list make price mpg in -5/L, clean

* Cars with price > 10000 and mpg >= 20
list make price mpg if price > 10000 & mpg >= 20 ///
    & !missing(price, mpg), clean

* Foreign cars with mpg > 25
count if foreign == 1 & mpg > 25 & !missing(mpg)

* Analysis:
* if selects observations based on conditions.
* in selects observations based on their positions.
* Numeric missing values in Stata exceed all finite numbers.
* Missing values must be excluded from greater-than comparisons.


* =======================================================================
* MEMBER 2 - EXPLORATORY DATA ANALYSIS AND FEATURE ENGINEERING
* LESSONS 6-8
* =======================================================================

* -----------------------------------------------------------------------
* LESSON 6. Frequency tables and group summaries
* -----------------------------------------------------------------------

tabulate foreign, missing

tabulate foreign, nolabel

tabstat price mpg, by(foreign) ///
    statistics(n mean sd min max)

* Analysis:
* Differences in group means do not establish causality.
* Other vehicle characteristics may explain the differences.


* -----------------------------------------------------------------------
* LESSON 7. Data visualization
* -----------------------------------------------------------------------

* 7.1 Histogram
histogram price, percent ///
    title("Price distribution")

graph export "output/price_hist.png", replace


* 7.2 Boxplot
graph box price, over(foreign) ///
    title("Price by origin")

graph export "output/price_box.png", replace


* 7.3 Bar chart
graph bar (mean) price, over(foreign) ///
    title("Mean price")

graph export "output/price_bar.png", replace


* 7.4 Scatter plot and fitted line
twoway (scatter price weight) ///
       (lfit price weight), ///
       title("Price and vehicle weight")

graph export "output/price_weight.png", replace


* 7.5 Correlation
correlate price weight

* Analysis:
* The fitted line indicates the direction of association.
* Correlation does not establish a causal relationship.


* -----------------------------------------------------------------------
* LESSON 8. Create variables and handle missing values
* -----------------------------------------------------------------------

* Price per pound
generate double price_per_lb = price/weight ///
    if !missing(price, weight) & weight > 0

label variable price_per_lb "Price per pound"


* High-price indicator
quietly summarize price, detail

local med = r(p50)

generate byte highprice = (price > `med') ///
    if !missing(price)

label define highlbl ///
    0 "At/below median" ///
    1 "Above median"

label values highprice highlbl

label variable highprice "High price indicator"


* Average price by vehicle origin
egen double mean_price_origin = mean(price), by(foreign)

label variable mean_price_origin "Mean price by origin"


* Validate generated variables
tabulate highprice, missing

summarize price_per_lb mean_price_origin

assert missing(highprice) if missing(price)

* Analysis:
* The missing guard prevents unknown prices from being classified
* as high-price observations.


* =======================================================================
* MEMBER 3 - DATA TRANSFORMATION AND INTEGRATION
* LESSONS 9-11
* =======================================================================

* -----------------------------------------------------------------------
* LESSON 9. Categories, labels and sorting
* -----------------------------------------------------------------------

codebook foreign

generate str12 rep_class = "low" ///
    if rep78 <= 2 & !missing(rep78)

replace rep_class = "medium" ///
    if inrange(rep78, 3, 4)

replace rep_class = "high" ///
    if rep78 == 5

encode rep_class, generate(rep_class_id)

label variable rep_class_id "Repair classification"

tabulate rep_class_id, missing


* Sort by price in descending order
gsort -price

list make price mpg in 1/10, clean

* Analysis:
* encode converts string categories into labeled numeric values.
* destring converts numeric strings into numeric values.


* -----------------------------------------------------------------------
* LESSON 10. Keep, drop and safe data backup
* -----------------------------------------------------------------------

preserve

keep if foreign == 1

keep make price mpg weight foreign

save "output/foreign_only.dta", replace

restore

count

assert _N == 74

* Analysis:
* Without preserve and restore, keep removes observations
* or variables from the dataset currently in memory.


* -----------------------------------------------------------------------
* LESSON 11A. Append observations
* -----------------------------------------------------------------------

* Create domestic dataset
preserve

keep if foreign == 0

save "output/domestic.dta", replace

restore


* Create imported dataset
preserve

keep if foreign == 1

save "output/imported.dta", replace

restore


* Append both datasets
use "output/domestic.dta", clear

append using "output/imported.dta"

count

assert _N == 74

save "output/auto_appended.dta", replace


* -----------------------------------------------------------------------
* LESSON 11B. Merge variables using a unique key
* -----------------------------------------------------------------------

sysuse auto, clear

preserve

keep make price foreign

isid make

save "output/auto_price.dta", replace

restore


* Create master dataset
keep make mpg weight

isid make


* Merge datasets
merge 1:1 make using "output/auto_price.dta"

tabulate _merge

assert _merge == 3

assert _N == 74

save "output/auto_merged.dta", replace

* Analysis:
* Append combines observations vertically.
* Merge combines datasets using matching keys.
*
* _merge = 1: Master dataset only.
* _merge = 2: Using dataset only.
* _merge = 3: Matched observations.
*
* Merge does not always increase the number of observations.


* =======================================================================
* MEMBER 4 - STATISTICAL MODELING AND REPORTING
* LESSONS 12-13
* =======================================================================

* -----------------------------------------------------------------------
* LESSON 12. Statistical inference and regression
* -----------------------------------------------------------------------

sysuse auto, clear


* 12.1 Confidence interval of mean price
mean price


* 12.2 Independent samples t-test
ttest price, by(foreign)

local p_ttest = r(p)

display "T-test p-value: " `p_ttest'

* H0: Mean price of domestic cars equals mean price of foreign cars.
* H1: Mean prices are different.
* Reject H0 when p-value < 0.05 at the 5% significance level.


* 12.3 Multiple linear regression
regress price weight mpg i.foreign

local r2_full = e(r2)


* 12.4 Predicted values
predict double price_hat if e(sample), xb

label variable price_hat "Predicted vehicle price"


* 12.5 Residuals
predict double resid if e(sample), residuals

label variable resid "Regression residual"

summarize resid


* 12.6 Residual versus fitted plot
rvfplot, yline(0)

graph export "output/residual_fitted.png", replace

* Analysis:
* Regression coefficients describe conditional associations.
* They do not automatically represent causal effects.


* -----------------------------------------------------------------------
* LESSON 13. Export results to Excel
* -----------------------------------------------------------------------

quietly summarize price

local avg_price = r(mean)

quietly summarize mpg

local avg_mpg = r(mean)


putexcel set "output/descriptive_summary.xlsx", replace

putexcel A1 = "Indicator" B1 = "Mean"

putexcel A2 = "Price" B2 = (`avg_price')

putexcel A3 = "MPG" B3 = (`avg_mpg')

* The Word report will be finalized after the extensions.
* Code and logs provide reproducible evidence beyond static screenshots.


* =======================================================================
* EXTENDED EXERCISES
* =======================================================================


* =======================================================================
* EXTENSION A - MEMBER 1
* Fuel efficiency classification
* =======================================================================

sysuse auto, clear

generate byte fuel_group = .

replace fuel_group = 1 ///
    if mpg < 20 & !missing(mpg)

replace fuel_group = 2 ///
    if mpg >= 20 & mpg < 25 & !missing(mpg)

replace fuel_group = 3 ///
    if mpg >= 25 & !missing(mpg)


label define fuel_lbl ///
    1 "Low" ///
    2 "Medium" ///
    3 "High"

label values fuel_group fuel_lbl

label variable fuel_group "Fuel efficiency classification"


* Frequency table
tabulate fuel_group, missing


* Bar chart
graph bar (count) mpg, over(fuel_group) ///
    title("Fuel efficiency groups") ///
    ytitle("Number of vehicles")

graph export "output/fuel_group.png", replace


* Save dataset
save "output/auto_fuel_group.dta", replace

* Analysis:
* Low: MPG below 20.
* Medium: MPG from 20 to below 25.
* High: MPG of at least 25.
* Higher MPG indicates greater fuel efficiency.


* =======================================================================
* EXTENSION B - MEMBER 2
* Top 5 vehicles by price per pound
* =======================================================================

sysuse auto, clear


* Generate price per pound
generate double price_per_lb = price/weight ///
    if !missing(price, weight) & weight > 0

label variable price_per_lb "Price per pound"


* Exclude missing values
keep if !missing(price_per_lb)


* Sort in descending order
gsort -price_per_lb make


* Keep top 5 observations
keep in 1/5


* Display results
list make price weight price_per_lb, clean


* Export results
export delimited using ///
    "output/top5_price_per_lb.csv", replace

* Analysis:
* Missing price and weight values are excluded.
* Weight must be greater than zero to avoid division by zero.
* Missing ratios are removed before descending sorting.
* Ties are ordered by vehicle name.


* =======================================================================
* EXTENSION C - MEMBER 3
* Compare price and MPG by vehicle origin
* =======================================================================

sysuse auto, clear


* Descriptive statistics
tabstat price mpg, by(foreign) ///
    statistics(n mean sd)


* Calculate group means
quietly summarize price if foreign == 0

local pd : display %9.2f r(mean)

quietly summarize price if foreign == 1

local pf : display %9.2f r(mean)

quietly summarize mpg if foreign == 0

local md : display %9.2f r(mean)

quietly summarize mpg if foreign == 1

local mf : display %9.2f r(mean)


* Chart 1: Mean price by origin
graph bar (mean) price, over(foreign) ///
    title("Mean price by origin") ///
    ytitle("Average price")

graph export "output/origin_price.png", replace


* Chart 2: Mean MPG by origin
graph bar (mean) mpg, over(foreign) ///
    title("Mean MPG by origin") ///
    ytitle("Average MPG")

graph export "output/origin_mpg.png", replace


* Create Word report
putdocx begin

putdocx paragraph, style(Title)

putdocx text ("Extension C: Vehicle origin comparison")


* Discussion: 100-150 words
putdocx paragraph

putdocx text ("Domestic cars have a mean price of `pd' dollars, compared with `pf' dollars for foreign cars. Average fuel efficiency is `md' miles per gallon for domestic cars and `mf' for foreign cars. The two charts summarize these differences using group means. Higher MPG indicates that a vehicle travels farther on one gallon of fuel. However, averages alone do not describe the full distribution of prices or fuel efficiency within each group. Differences may reflect vehicle weight, design, or other characteristics rather than origin itself. The sample is small and historical, so these results should not be generalized to the current automobile market. Further analysis should examine variability, potential confounders, and statistical uncertainty before drawing stronger conclusions.")


* Insert price chart
putdocx paragraph

putdocx image "output/origin_price.png"


* Insert MPG chart
putdocx paragraph

putdocx image "output/origin_mpg.png"


* Save Word report
putdocx save "output/extension_C_report.docx", replace


* =======================================================================
* EXTENSION D - MEMBER 4
* Compare multiple and simple linear regression models
* =======================================================================

sysuse auto, clear


* Model 1: Multiple linear regression
regress price weight mpg i.foreign

generate byte common_sample = e(sample)

local r2_full = e(r2)


* Model 2: Simple linear regression
* Use the same observations as Model 1
regress price weight if common_sample

local r2_simple = e(r2)


* Compare R-squared
display "========================================"

display "REGRESSION MODEL COMPARISON"

display "========================================"

display "Full model R-squared: " `r2_full'

display "Weight-only R-squared: " `r2_simple'

display "Difference: " (`r2_full' - `r2_simple')


* Export comparison to Excel
putexcel set "output/model_comparison.xlsx", replace

putexcel A1 = "Model" B1 = "R-squared"

putexcel A2 = "Weight + MPG + Origin" B2 = (`r2_full')

putexcel A3 = "Weight only" B3 = (`r2_simple')

* Analysis:
* Both models use the same sample.
* Adding predictors cannot reduce ordinary R-squared.
* Higher in-sample R-squared does not establish causality.
* Higher R-squared does not guarantee out-of-sample accuracy.


* =======================================================================
* FINAL REPORT - MEMBER 4
* =======================================================================

* Format numerical results
local p_fmt : display %9.4f `p_ttest'

local rfull : display %9.4f `r2_full'

local rsimple : display %9.4f `r2_simple'

local ap : display %9.2f `avg_price'

local am : display %9.2f `avg_mpg'


* Initialize Word report
putdocx begin


* -----------------------------------------------------------------------
* Report title
* -----------------------------------------------------------------------

putdocx paragraph, style(Title)

putdocx text ("Introduction to STATA: Laboratory Report")


* -----------------------------------------------------------------------
* Group information
* -----------------------------------------------------------------------

putdocx paragraph, style(Heading1)

putdocx text ("1. Group Information")

putdocx paragraph

putdocx text ("Member 1: [Full name - Student ID]")

putdocx paragraph

putdocx text ("Member 2: [Full name - Student ID]")

putdocx paragraph

putdocx text ("Member 3: [Full name - Student ID]")

putdocx paragraph

putdocx text ("Member 4: [Full name - Student ID]")


* -----------------------------------------------------------------------
* Task allocation
* -----------------------------------------------------------------------

putdocx paragraph, style(Heading1)

putdocx text ("2. Task Allocation")

putdocx paragraph

putdocx text ("Member 1: Lessons 1-5 and Extension A.")

putdocx paragraph

putdocx text ("Member 2: Lessons 6-8 and Extension B.")

putdocx paragraph

putdocx text ("Member 3: Lessons 9-11 and Extension C.")

putdocx paragraph

putdocx text ("Member 4: Lessons 12-13 and Extension D.")


* -----------------------------------------------------------------------
* Dataset and descriptive statistics
* -----------------------------------------------------------------------

putdocx paragraph, style(Heading1)

putdocx text ("3. Data and Descriptive Statistics")

putdocx paragraph

putdocx text ("The built-in auto dataset contains 74 vehicles. Mean price is `ap' dollars and mean MPG is `am'. Numeric missing values were excluded from greater-than filters and ratio calculations.")


* Summary table
putdocx table summary = (3,2)

putdocx table summary(1,1) = ("Indicator")

putdocx table summary(1,2) = ("Mean")

putdocx table summary(2,1) = ("Price")

putdocx table summary(2,2) = (`avg_price')

putdocx table summary(3,1) = ("MPG")

putdocx table summary(3,2) = (`avg_mpg')


* -----------------------------------------------------------------------
* Data visualization
* -----------------------------------------------------------------------

putdocx paragraph, style(Heading1)

putdocx text ("4. Exploratory Data Analysis")


* Histogram
putdocx paragraph, style(Heading2)

putdocx text ("4.1 Price Distribution")

putdocx paragraph

putdocx image "output/price_hist.png", width(5)


* Boxplot
putdocx paragraph, style(Heading2)

putdocx text ("4.2 Price by Vehicle Origin")

putdocx paragraph

putdocx image "output/price_box.png", width(5)


* Bar chart
putdocx paragraph, style(Heading2)

putdocx text ("4.3 Mean Price Comparison")

putdocx paragraph

putdocx image "output/price_bar.png", width(5)


* Scatter plot
putdocx paragraph, style(Heading2)

putdocx text ("4.4 Price and Vehicle Weight")

putdocx paragraph

putdocx image "output/price_weight.png", width(5)


* Fuel efficiency
putdocx paragraph, style(Heading2)

putdocx text ("4.5 Fuel Efficiency Classification")

putdocx paragraph

putdocx image "output/fuel_group.png", width(5)


* -----------------------------------------------------------------------
* Data integration
* -----------------------------------------------------------------------

putdocx paragraph, style(Heading1)

putdocx text ("5. Data Transformation and Integration")

putdocx paragraph

putdocx text ("The append operation recovered all 74 observations. The one-to-one merge matched all vehicle keys. Preserve and restore were used to prevent permanent changes to the main dataset.")


* -----------------------------------------------------------------------
* Statistical inference
* -----------------------------------------------------------------------

putdocx paragraph, style(Heading1)

putdocx text ("6. Statistical Inference")

putdocx paragraph

putdocx text ("The two-sided t-test p-value for the difference in mean price is `p_fmt'. Compare this value with the significance level of 0.05 to assess the null hypothesis of equal means.")


* -----------------------------------------------------------------------
* Regression analysis
* -----------------------------------------------------------------------

putdocx paragraph, style(Heading1)

putdocx text ("7. Regression Analysis")

putdocx paragraph

putdocx text ("The full regression R-squared is `rfull'. The weight-only model R-squared is `rsimple'. These values measure in-sample explanatory power and do not imply causality.")


* Residual plot
putdocx paragraph

putdocx image "output/residual_fitted.png", width(5)


* -----------------------------------------------------------------------
* Extended exercises
* -----------------------------------------------------------------------

putdocx paragraph, style(Heading1)

putdocx text ("8. Extended Exercises")

putdocx paragraph

putdocx text ("Extension A classifies vehicles into three fuel efficiency groups.")

putdocx paragraph

putdocx text ("Extension B identifies the five vehicles with the highest valid price-per-pound ratios.")

putdocx paragraph

putdocx text ("Extension C compares average price and fuel efficiency between domestic and foreign vehicles.")

putdocx paragraph

putdocx text ("Extension D compares the explanatory power of two regression models.")


* -----------------------------------------------------------------------
* Conclusion
* -----------------------------------------------------------------------

putdocx paragraph, style(Heading1)

putdocx text ("9. Conclusion")

putdocx paragraph

putdocx text ("This laboratory exercise demonstrates fundamental Stata operations, including data preparation, descriptive statistics, visualization, feature engineering, data integration, statistical inference and regression analysis.")

putdocx paragraph

putdocx text ("The Do-file, session log, datasets, figures and exported reports provide a reproducible analytical workflow.")


* Save final report
putdocx save "output/TH01_report.docx", replace


* =======================================================================
* REVIEW QUESTIONS
* =======================================================================

* QUESTION 1:
* What is the difference between .do and .dta?
*
* Answer:
* .do stores Stata commands.
* .dta stores datasets and their metadata.


* QUESTION 2:
* What are the roles of Command Window and Do-file Editor?
*
* Answer:
* Command Window executes commands interactively.
* Do-file Editor creates and manages reproducible scripts.


* QUESTION 3:
* When should describe, codebook, summarize and tabulate be used?
*
* Answer:
* describe: Inspect dataset structure.
* codebook: Inspect variable metadata and values.
* summarize: Calculate descriptive statistics.
* tabulate: Calculate frequency distributions.


* QUESTION 4:
* What is the difference between if and in?
*
* Answer:
* if selects observations based on conditions.
* in selects observations based on their positions.


* QUESTION 5:
* Why must missing values be checked in comparisons?
*
* Answer:
* Numeric missing values in Stata are greater than finite numbers.
* Missing observations may incorrectly satisfy > or >= conditions.


* QUESTION 6:
* Compare generate, replace and egen.
*
* Answer:
* generate creates new variables.
* replace modifies existing variables.
* egen provides extended variable-generation functions.


* QUESTION 7:
* Compare histogram, boxplot and scatter plot.
*
* Answer:
* Histogram displays a variable distribution.
* Boxplot displays quantiles, variability and potential outliers.
* Scatter plot displays relationships between two variables.


* QUESTION 8:
* Why are variable labels and value labels important?
*
* Answer:
* Variable labels explain the meanings of variables.
* Value labels explain coded categories.


* QUESTION 9:
* Compare append and merge.
*
* Answer:
* Append combines observations vertically.
* Merge combines datasets using matching keys.
* _merge identifies matched and unmatched observations.


* QUESTION 10:
* What is required for a reproducible report?
*
* Answer:
* Source data.
* Do-file.
* Session log.
* Generated datasets.
* Figures and tables.
* Documented analytical results.


* =======================================================================
* FINAL VALIDATION
* =======================================================================

display "========================================"

display "VALIDATING OUTPUT FILES"

display "========================================"


foreach f in ///
    auto_original.dta ///
    auto_original.csv ///
    foreign_only.dta ///
    domestic.dta ///
    imported.dta ///
    auto_appended.dta ///
    auto_price.dta ///
    auto_merged.dta ///
    price_hist.png ///
    price_box.png ///
    price_bar.png ///
    price_weight.png ///
    residual_fitted.png ///
    descriptive_summary.xlsx ///
    TH01_report.docx ///
    fuel_group.png ///
    auto_fuel_group.dta ///
    top5_price_per_lb.csv ///
    origin_price.png ///
    origin_mpg.png ///
    extension_C_report.docx ///
    model_comparison.xlsx {

    confirm file "output/`f'"

    display "PASS: `f'"
}


display "========================================"

display "ALL OUTPUT FILES CONFIRMED"

display "TH01 COMPLETED SUCCESSFULLY"

display "========================================"


log close

confirm file "output/TH01_session.log"


* =======================================================================
* OPTIONAL LESSON 14 - UCLA HS0 DATASET
* Requires Internet access
* Run separately by uncommenting the commands below.
* =======================================================================

* use "https://stats.idre.ucla.edu/stat/data/hs0.dta", clear

* count

* describe

* generate byte highmath = (math > 60) if !missing(math)

* label define mathlab 0 "low" 1 "high"

* label values highmath mathlab

* tabulate highmath

* scatter write math

* regress write read math

* Analysis:
* The same data loading, descriptive statistics, variable generation,
* labeling, visualization and regression commands can be applied
* to different datasets.


* =======================================================================
* END OF DO-FILE
* =======================================================================
