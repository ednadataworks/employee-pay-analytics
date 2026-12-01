# employee-pay-analytics
Statistical modeling of employee compensation using regression, nonlinear models and classification.

# 📈 Employee Pay Analytics

### Statistical Modeling · Regression · HR Analytics

An end-to-end analytics project exploring how **professional experience, company seniority, and job level relate to employee hourly pay**.

The project combines **data preparation, statistical modeling, model evaluation, and business interpretation** to better understand compensation patterns.

## 🎯 Business Question

> **How do professional experience, company seniority, and job level relate to hourly pay?**

The analysis addresses two objectives:

- **Explain & predict hourly pay**
- **Identify profiles most likely to belong to the high-pay group**

## 📊 Data

The original dataset contains **400 employee observations** covering:

`Professional Experience` · `Company Seniority` · `Job Level` · `Hourly Pay` · `Environment Satisfaction`

After data quality checks and preprocessing, the final analytical sample contains **358 observations**.

## 🧠 Approach

The project follows an end-to-end analytical workflow:

**Data Audit → Cleaning → Modeling → Validation → Business Interpretation**

Models explored:

- Multiple Linear Regression
- Polynomial Regression
- Natural Splines
- Generalized Additive Models (GAM)
- Logistic Regression
- Logistic Models with Nonlinear Effects

Model performance was evaluated using **cross-validation, RMSE, MAE, sensitivity, specificity, and diagnostic analysis**.

## 📈 Key Insights

**Experience does not have a purely linear relationship with compensation.**  
The analysis identified a nonlinear pattern where hourly pay rises more strongly during earlier career stages before progressively plateauing.

**Job level is strongly associated with compensation.**  
Higher hierarchical levels are associated with higher hourly pay and a greater probability of belonging to the high-pay group.

**Nonlinear modeling improves predictions.**  
Natural spline models better captured compensation dynamics than the linear baseline and improved out-of-sample predictive performance.

## 💼 Business Value

This project illustrates how statistical modeling can support questions around:

- Compensation structure
- Internal pay equity
- Workforce planning
- Employee retention
- Data-driven HR decision-making

The results represent **statistical associations rather than causal relationships** and should be interpreted accordingly.

## 🛠️ Skills & Tools

`R` · `Data Cleaning` · `Statistical Modeling` · `Linear Regression` · `Logistic Regression` · `Natural Splines` · `GAM` · `Cross-Validation` · `Model Diagnostics` · `HR Analytics`

## 👥 Project Context

**Academic group project · MSc Artificial Intelligence & Business Analytics**

This project was developed collaboratively as part of my MSc coursework.

The repository showcases the project's analytical methodology, statistical reasoning, and business interpretation.

## 🔍 Methodological Reflection

One limitation identified in the original academic analysis is that missing-value imputation was performed before the train-test split.

A more rigorous production-oriented implementation would perform the split first and fit the preprocessing pipeline exclusively on the training data to prevent information leakage.

This represents one of the improvements I would implement when extending the project.

## 🚀 Next Steps

- Build a fully leakage-free preprocessing pipeline
- Explore additional predictive models
- Add model explainability
- Evaluate model fairness
- Develop an interactive compensation analytics dashboard
