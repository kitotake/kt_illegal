-- ═══════════════════════════════════════════════════════════════
--  kt_illegal — Script SQL d'initialisation
--  À importer une seule fois dans ta base de données FiveM
-- ═══════════════════════════════════════════════════════════════

-- ─────────────────────────────────────────────────────────────
--  TABLE : plantes en cours de culture
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS `kt_illegal_plants` (
    `id`            INT          NOT NULL AUTO_INCREMENT,
    `drug`          VARCHAR(32)  NOT NULL,
    `owner`         VARCHAR(64)  NOT NULL,
    `coords_x`      FLOAT        NOT NULL,
    `coords_y`      FLOAT        NOT NULL,
    `coords_z`      FLOAT        NOT NULL,
    `heading`       FLOAT        NOT NULL DEFAULT 0,
    `stage`         TINYINT      NOT NULL DEFAULT 1,
    `water_level`   TINYINT      NOT NULL DEFAULT 100,
    `has_lamp`      TINYINT(1)   NOT NULL DEFAULT 0,
    `fertilized`    TINYINT(1)   NOT NULL DEFAULT 0,
    `planted_at`    BIGINT       NOT NULL,
    `last_watered`  BIGINT       NOT NULL,
    `stage_started` BIGINT       NOT NULL,
    PRIMARY KEY (`id`),
    INDEX `idx_owner`       (`owner`),
    INDEX `idx_drug`        (`drug`),
    INDEX `idx_owner_drug`  (`owner`, `drug`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ─────────────────────────────────────────────────────────────
--  TABLE : cooldowns de vente (persistés entre redémarrages)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS `kt_illegal_sell_cooldowns` (
    `id`           INT         NOT NULL AUTO_INCREMENT,
    `owner`        VARCHAR(64) NOT NULL,
    `drug`         VARCHAR(32) NOT NULL,
    `dealer_label` VARCHAR(64) NOT NULL,
    `last_sell`    BIGINT      NOT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_owner_drug_dealer` (`owner`, `drug`, `dealer_label`),
    INDEX `idx_owner` (`owner`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ─────────────────────────────────────────────────────────────
--  TABLE : état du marché noir (demande par dealer)
--  demand_current : demande restante (float, 0 = saturé)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS `kt_illegal_market_state` (
    `dealer_id`      VARCHAR(64)    NOT NULL,
    `demand_current` DECIMAL(10,2)  NOT NULL DEFAULT 0,
    PRIMARY KEY (`dealer_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ─────────────────────────────────────────────────────────────
--  TABLE : historique des croisements (optionnel — stats admin)
-- ─────────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS `kt_illegal_breeding_log` (
    `id`          INT         NOT NULL AUTO_INCREMENT,
    `owner`       VARCHAR(64) NOT NULL,
    `recipe_id`   VARCHAR(64) NOT NULL,
    `success`     TINYINT(1)  NOT NULL DEFAULT 0,
    `created_at`  BIGINT      NOT NULL,
    PRIMARY KEY (`id`),
    INDEX `idx_owner` (`owner`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `kt_illegal_labs` (
    `id`       INT         NOT NULL AUTO_INCREMENT,
    `drug`     VARCHAR(32) NOT NULL,
    `owner`    VARCHAR(64) NOT NULL,
    `coords_x` FLOAT       NOT NULL,
    `coords_y` FLOAT       NOT NULL,
    `coords_z` FLOAT       NOT NULL,
    `heading`  FLOAT       NOT NULL DEFAULT 0,
    `active`   TINYINT(1)  NOT NULL DEFAULT 0,
    PRIMARY KEY (`id`),
    INDEX `idx_owner` (`owner`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
