#this is file which was originally used to estimate the indirect ab from the multilevel
#mediation power analysis. The Jackknife approach spent too high computaitonal time
#I decided not use it. But the function might be helpful in the future.



jackknife_ab <- function(ds) {
  fit1 <- lmerTest::lmer(mediator ~ group + bash0 + (1 | site),
                         data = ds, REML = FALSE)
  fit2 <- lme4::glmer(y ~ group + m_within + m_between + bash0 + y0 + (1 | site),
                      data = ds, family = binomial(link = "logit"),
                      control = lme4::glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 200000))
  )

  sites <- unique(ds$site)
  J     <- length(sites)

  if (J < 3) {
    stop("Insufficient sites for jackknife.")
  }

  jk_coef <- vapply(
    sites,

    function(j) {

      ds_j <- droplevels(
        ds[ds$site != j, , drop = FALSE]
      )

      tryCatch(
        {fit1 <- suppressMessages(
          suppressWarnings(
            update(fit1, data = ds_j))
        )

        fit2 <- suppressMessages(
          suppressWarnings(
            update(fit2, data = ds_j))
        )

        if (
          length(fit1@optinfo$conv$lme4$messages[
            !grepl("boundary \\(singular\\)",
                   fit1@optinfo$conv$lme4$messages)
          ]) > 0 ||
          length(fit2@optinfo$conv$lme4$messages[
            !grepl("boundary \\(singular\\)",
                   fit2@optinfo$conv$lme4$messages)
          ]) > 0
        ) {
          return(c(NA_real_, NA_real_))
        }

        c(
          unname(lme4::fixef(fit1)["group"]),
          unname(lme4::fixef(fit2)["m_within"])
        )

        },
        error = function(e) {
          c(NA_real_, NA_real_)
        }
      )

    },

    FUN.VALUE = numeric(2)

  )

  jk_coef <- t(jk_coef)

  # Do not silently discard failed jackknife fits

  if (any(!is.finite(jk_coef))) {
    stop("One or more jackknife fits failed.")
  }

  jk_centered <- sweep(
    jk_coef,
    MARGIN = 2,
    STATS = colMeans(jk_coef),
    FUN = "-"
  )

  Sigma_jk <- (J - 1) / J *
    crossprod(jk_centered)

  return(Sigma_jk)
}