import { buildDesiredRecords } from "../../../scripts/cloudflare/dns_records.mjs";

const trimOrEmpty = (value) => (value == null ? "" : String(value).trim());

const sleep = (milliseconds) =>
  new Promise((resolve) => setTimeout(resolve, milliseconds));

const recordKey = (record) => `${record.type} ${record.name}`;

const isIdenticalRecordExistsError = (error) =>
  error instanceof Error &&
  error.message.includes("An identical record already exists.");

const isRecordConflictError = (error) =>
  error instanceof Error && error.message.includes('"code":81053');

const sameRecord = (current, record) =>
  current.name === record.name &&
  current.content === record.content &&
  current.proxied === record.proxied &&
  current.ttl === record.ttl;

const conflictingRecordsFor = (record, existingRecords) => {
  if (record.type === "CNAME") {
    return existingRecords.filter((current) => current.type !== "CNAME");
  }

  return existingRecords.filter((current) => current.type === "CNAME");
};

const buildRetryWaitMs = (retryDelayMs, attempt) =>
  retryDelayMs * 2 ** (attempt - 1);

const requestJsonFactory =
  (fetchImpl, headers) =>
  async (url, options = {}) => {
    const response = await fetchImpl(url, {
      ...options,
      headers: {
        ...headers,
        ...(options.headers || {}),
      },
    });

    const payload = await response.json();
    if (!payload.success) {
      throw new Error(`${url} failed: ${JSON.stringify(payload.errors)}`);
    }

    return payload.result;
  };

const zoneMatchesDomain = (zoneName, domain) =>
  domain === zoneName || domain.endsWith(`.${zoneName}`);

const validateZoneForDomain = async (requestJson, zoneId, domain) => {
  const zone = await requestJson(
    `https://api.cloudflare.com/client/v4/zones/${zoneId}`,
  );

  if (!zoneMatchesDomain(zone.name, domain)) {
    throw new Error(
      `Cloudflare zone ${zone.name} does not manage domain ${domain}`,
    );
  }
};

const waitForVisibleRecord = async (
  record,
  listRecordsByName,
  retryDelayMs,
  maxCreateAttempts,
) => {
  for (let attempt = 1; attempt <= maxCreateAttempts; attempt += 1) {
    const existingRecords = await listRecordsByName(record.name);
    const currentRecord = existingRecords.find(
      (current) => current.type === record.type,
    );

    if (currentRecord) {
      return { existingRecords, currentRecord };
    }

    if (attempt < maxCreateAttempts && retryDelayMs > 0) {
      await sleep(buildRetryWaitMs(retryDelayMs, attempt));
    }
  }

  return null;
};

const deleteRecord = async (id, requestJson, zoneId) => {
  await requestJson(
    `https://api.cloudflare.com/client/v4/zones/${zoneId}/dns_records/${id}`,
    {
      method: "DELETE",
    },
  );
};

const updateRecord = async (
  record,
  currentRecord,
  requestJson,
  zoneId,
  logger,
) => {
  await requestJson(
    `https://api.cloudflare.com/client/v4/zones/${zoneId}/dns_records/${currentRecord.id}`,
    {
      method: "PUT",
      body: JSON.stringify(record),
    },
  );

  logger.log(`updated ${recordKey(record)}`);
};

const createRecordWithConflictRetry = async (record, context, attempt = 1) => {
  const {
    requestJson,
    listRecordsByName,
    zoneId,
    retryDelayMs,
    maxCreateAttempts,
    logger,
  } = context;

  try {
    await requestJson(
      `https://api.cloudflare.com/client/v4/zones/${zoneId}/dns_records`,
      {
        method: "POST",
        body: JSON.stringify(record),
      },
    );

    logger.log(`created ${recordKey(record)}`);
    return;
  } catch (error) {
    if (!isIdenticalRecordExistsError(error) && !isRecordConflictError(error)) {
      throw error;
    }

    const visibleRecord = await waitForVisibleRecord(
      record,
      listRecordsByName,
      retryDelayMs,
      maxCreateAttempts,
    );

    if (visibleRecord) {
      const { existingRecords, currentRecord } = visibleRecord;

      if (sameRecord(currentRecord, record)) {
        logger.log(`unchanged ${recordKey(record)}`);
        return;
      }

      const conflictingRecords = conflictingRecordsFor(record, existingRecords);

      for (const current of conflictingRecords) {
        await deleteRecord(current.id, requestJson, zoneId);
        logger.log(`deleted ${recordKey(current)}`);
      }

      if (attempt >= maxCreateAttempts) {
        throw error;
      }

      if (retryDelayMs > 0) {
        await sleep(buildRetryWaitMs(retryDelayMs, attempt));
      }

      await updateRecord(record, currentRecord, requestJson, zoneId, logger);
      return;
    }

    const existingRecords = await listRecordsByName(record.name);
    const currentRecord = existingRecords.find(
      (current) => current.type === record.type,
    );

    if (currentRecord) {
      if (sameRecord(currentRecord, record)) {
        logger.log(`unchanged ${recordKey(record)}`);
        return;
      }

      const conflictingRecords = conflictingRecordsFor(record, existingRecords);

      for (const current of conflictingRecords) {
        await deleteRecord(current.id, requestJson, zoneId);
        logger.log(`deleted ${recordKey(current)}`);
      }

      if (attempt >= maxCreateAttempts) {
        throw error;
      }

      if (retryDelayMs > 0) {
        await sleep(buildRetryWaitMs(retryDelayMs, attempt));
      }

      await updateRecord(record, currentRecord, requestJson, zoneId, logger);
      return;
    }

    const conflictingRecords = conflictingRecordsFor(record, existingRecords);

    if (conflictingRecords.length > 0) {
      for (const current of conflictingRecords) {
        await deleteRecord(current.id, requestJson, zoneId);
        logger.log(`deleted ${recordKey(current)}`);
      }
    }

    if (attempt >= maxCreateAttempts) {
      throw error;
    }

    if (retryDelayMs > 0) {
      await sleep(buildRetryWaitMs(retryDelayMs, attempt));
    }

    return createRecordWithConflictRetry(record, context, attempt + 1);
  }
};

export const ensureCloudflareDnsRecords = async ({
  apiToken,
  zoneId,
  domain,
  rootTarget,
  validateZone = false,
  wildcardEnabled = false,
  wwwTarget = "",
  wildcardTarget = "",
  retryDelayMs = 2000,
  maxCreateAttempts = 8,
  fetchImpl = fetch,
  logger = console,
}) => {
  const normalizedDomain = trimOrEmpty(domain);
  const normalizedRootTarget = trimOrEmpty(rootTarget);
  const normalizedWwwTarget = trimOrEmpty(wwwTarget);
  const normalizedWildcardTarget = trimOrEmpty(wildcardTarget);

  if (normalizedDomain === "") {
    throw new Error("domain is required");
  }

  if (normalizedRootTarget === "") {
    throw new Error("rootTarget is required");
  }

  if (!Number.isInteger(retryDelayMs) || retryDelayMs < 0) {
    throw new Error("retryDelayMs must be a non-negative integer");
  }

  if (!Number.isInteger(maxCreateAttempts) || maxCreateAttempts < 1) {
    throw new Error("maxCreateAttempts must be a positive integer");
  }

  const headers = {
    Authorization: `Bearer ${apiToken}`,
    "Content-Type": "application/json",
  };

  const requestJson = requestJsonFactory(fetchImpl, headers);

  if (validateZone) {
    await validateZoneForDomain(requestJson, zoneId, normalizedDomain);
  }

  const listRecords = (type, name) =>
    requestJson(
      `https://api.cloudflare.com/client/v4/zones/${zoneId}/dns_records?type=${encodeURIComponent(type)}&name=${encodeURIComponent(name)}`,
    );

  const listRecordsByName = (name) =>
    requestJson(
      `https://api.cloudflare.com/client/v4/zones/${zoneId}/dns_records?name=${encodeURIComponent(name)}`,
    );

  const desiredRecords = buildDesiredRecords({
    domain: normalizedDomain,
    rootTarget: normalizedRootTarget,
    wildcardEnabled,
    wwwTarget: normalizedWwwTarget || normalizedRootTarget,
    wildcardTarget: normalizedWildcardTarget || normalizedRootTarget,
  });

  const context = {
    requestJson,
    listRecordsByName,
    zoneId,
    retryDelayMs,
    maxCreateAttempts,
    logger,
  };

  const upsertRecord = async (record) => {
    const existing = await listRecords(record.type, record.name);

    if (existing.length > 1) {
      throw new Error(
        `Expected at most one DNS record for ${recordKey(record)}, found ${existing.length}`,
      );
    }

    const payload = JSON.stringify(record);

    if (existing.length === 0) {
      const existingRecords = await listRecordsByName(record.name);
      const currentRecord = existingRecords.find(
        (current) => current.type === record.type,
      );

      if (currentRecord) {
        const conflictingRecords = conflictingRecordsFor(
          record,
          existingRecords,
        );

        for (const current of conflictingRecords) {
          if (current.id === currentRecord.id) {
            continue;
          }

          await deleteRecord(current.id, requestJson, zoneId);
          logger.log(`deleted ${recordKey(current)}`);
        }

        if (sameRecord(currentRecord, record)) {
          logger.log(`unchanged ${recordKey(record)}`);
          return;
        }

        await updateRecord(record, currentRecord, requestJson, zoneId, logger);
        return;
      }

      await createRecordWithConflictRetry(record, context);
      return;
    }

    const current = existing[0];
    const isCurrentMatch =
      current.type === record.type && sameRecord(current, record);

    if (isCurrentMatch) {
      logger.log(`unchanged ${recordKey(record)}`);
      return;
    }

    const existingRecords = await listRecordsByName(record.name);
    const conflictingRecords = conflictingRecordsFor(record, existingRecords);

    for (const currentRecord of conflictingRecords) {
      await deleteRecord(currentRecord.id, requestJson, zoneId);
      logger.log(`deleted ${recordKey(currentRecord)}`);
    }

    await updateRecord(record, current, requestJson, zoneId, logger);
  };

  for (const record of desiredRecords) {
    await upsertRecord(record);
  }

  logger.log(`DNS records ensured for ${normalizedDomain}`);
};
