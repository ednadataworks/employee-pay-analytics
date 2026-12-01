# 📈 Employee Pay Analytics

### Statistical Modeling · Regression · HR Analytics

An end-to-end analytics project exploring how **professional experience, company seniority, and job level relate to employee hourly pay**.

The project combines **data preparation, statistical modeling, model evaluation, and business interpretation** to better understand compensation patterns and support data-driven HR decisions.

## 🎯 Business Question

> **How do professional experience, company seniority, and job level relate to hourly pay?**

The analysis addresses two complementary objectives:

- **Explain and predict employee hourly pay**
- **Identify profiles most likely to belong to the high-pay group**

## 📊 Data

The original dataset contains **400 employee observations** across 7 variables:

`Professional Experience` · `Company Seniority` · `Job Level` · `Hourly Pay` · `Civil Status` · `Environment Satisfaction` · `High Pay Indicator`

The analysis includes data quality checks covering missing values, inconsistent observations, abnormal codes, and outliers.

After preprocessing, the final analytical sample contains **358 observations**.

## 🧠 Approach

The project follows an end-to-end analytical workflow:

**Data Audit → Cleaning → Modeling → Validation → Business Interpretation**

### Regression

Several approaches were explored to model hourly pay:

- Multiple Linear Regression
- Polynomial Regression
- Natural Splines
- Generalized Additive Models (GAM)

### Classification

To identify profiles more likely to belong to the high-pay group, the project explored:

- Logistic Regression
- Logistic Regression with Natural Splines
- Logistic GAM

### Model Evaluation

Models were evaluated using:

`Cross-Validation` · `RMSE` · `MAE` · `Accuracy` · `Sensitivity` · `Specificity` · `Residual Diagnostics`

## 📈 Key Insights

### Experience & Compensation

The relationship between professional experience and hourly pay is **not purely linear**.

The analysis identified a nonlinear pattern in which hourly pay increases more strongly during earlier career stages before progressively reaching a plateau.

### Job Level

**Job level is strongly associated with compensation.**

Higher hierarchical levels are associated with higher hourly pay and a higher probability of belonging to the high-pay group.

### Nonlinear Models Perform Better

The Natural Spline model captured compensation dynamics more effectively than the linear baseline.

On the test set, RMSE decreased from **5.11 for the linear baseline to 3.77 for the Natural Spline model**, representing an error reduction of approximately **26%**.

## 💼 Business Value

This project demonstrates how statistical modeling can support questions related to:

- Compensation structure
- Internal pay equity
- Workforce planning
- Employee retention
- Data-driven HR decision-making

The results represent **statistical associations rather than causal relationships** and should therefore support, rather than replace, broader organizational analysis and human judgment.

## 🙋‍♀️ My Contributions

As part of this collaborative project, my contributions included:

- **Data preparation & quality:** contributing to dataset auditing, identification of missing or inconsistent values, and preprocessing decisions.
- **Statistical analysis:** contributing to the implementation and interpretation of regression and nonlinear modeling approaches.
- **Model evaluation:** participating in model comparison and interpretation of validation and diagnostic metrics.
- **Business interpretation:** translating statistical findings into understandable insights related to compensation and career progression.
- **Critical analysis:** contributing to the discussion of model assumptions, methodological limitations, and potential improvements.
- **Project communication:** contributing to the synthesis and presentation of the analytical findings.

The project strengthened my ability to connect **statistical modeling, analytical rigor, and business interpretation** within an end-to-end data analysis.

## 🛠️ Skills & Tools

`R` · `Data Cleaning` · `MICE` · `Statistical Modeling` · `Linear Regression`

`Logistic Regression` · `Natural Splines` · `GAM` · `Cross-Validation`

`Model Diagnostics` · `Classification` · `HR Analytics` · `Business Interpretation`

## 👥 Project Context

**Academic Group Project · MSc Artificial Intelligence & Business Analytics**

This project was developed collaboratively as part of my MSc coursework.

The repository presents the analytical methodology, statistical reasoning, model evaluation, and business interpretation developed throughout the project.

## 🔍 Methodological Reflection

One limitation identified in the original analysis is that missing-value imputation was performed **before the train-test split**.

A more rigorous production-oriented implementation would split the data first and fit the preprocessing and imputation pipeline exclusively on the training data before applying the learned transformations to validation and test data.

Identifying this limitation provided an important lesson in **data leakage prevention and rigorous model evaluation**.

## 🚀 Next Steps

Potential extensions of this project include:

- Building a fully leakage-free preprocessing pipeline
- Exploring additional predictive models
- Adding model explainability
- Evaluating model fairness
- Testing model stability through repeated cross-validation
- Developing an interactive compensation analytics dashboard

## ⚠️ Responsible Use

This project was developed for **academic and portfolio purposes**.

Compensation-related models can have significant human consequences. Results should not be used to make real employment or compensation decisions without appropriate data validation, fairness assessment, domain expertise, and human oversight.
