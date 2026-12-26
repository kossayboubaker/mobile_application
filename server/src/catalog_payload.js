'use strict';

// Fonctions pures de construction des payloads catalogue. Extraites de
// seed.js pour être testables sans base de données (voir
// catalog_payload_test.js). Aucune dépendance à MongoDB ni à l'environnement.

// Document `local_video` d'un exercice, construit depuis le mapping vérifié
// `data/processed/local_video_mapping.json` (vidéos versionnées dans
// fitness_gym_works/). `path` est une URL locale normalisée servie par Express
// (/media/videos/...), jamais une URL distante inventée.
function exerciseLocalVideo(item) {
  return {
    path: item.url,
    file: item.file,
    source: 'fitness_gym_works',
    sha256: item.sha256 || null,
    bytes: item.bytes ?? null,
    duration_seconds: item.duration_seconds ?? null,
    width: item.width ?? null,
    height: item.height ?? null,
    orientation: item.orientation || null,
    attribution: 'SPORT ENERGY — média de démonstration local du projet',
  };
}

function catalogPayload(record, localVideo) {
  const muscles = [
    ...new Set([
      ...(record.muscleGroups || []),
      ...(record.primary_muscles || []),
      ...(record.secondary_muscles || []),
    ]),
  ];
  const asset = (kind) => {
    const media = record[kind];
    if (!media || !media.url) return null;
    const duration = media.durationSeconds ?? media.duration_seconds;
    return {
      url: media.url,
      license: media.license || '',
      licenseUrl: media.licenseUrl || media.license_url || '',
      sourceUrl: media.sourceUrl || media.source_url || '',
      ...(media.author ? { author: media.author } : {}),
      ...(kind === 'video' && typeof duration === 'number' ? { durationSeconds: duration } : {}),
    };
  };
  const payload = {
    name: record.name_fr || record.name || '',
    category: record.category || '',
    difficulty: record.difficulty || '',
    equipment: record.equipment || '',
    muscleGroups: muscles,
    instructions: record.instructions || [],
    metadataSource: record.metadataSource || record.metadata_source || null,
    metadataSourceUrl: record.metadataSourceUrl || record.metadata_source_url || null,
    metadataLicense: record.metadataLicense || record.metadata_license || null,
    metadataLicenseUrl: record.metadataLicenseUrl || record.metadata_license_url || null,
    metadataAuthor: record.metadataAuthor || record.metadata_author || null,
  };
  const image = asset('image');
  const video = asset('video');
  if (image) payload.image = image;
  if (video) payload.video = video;
  if (localVideo && localVideo.url) {
    payload.localVideo = localVideo.url;
    if (localVideo.attribution) payload.videoAttribution = localVideo.attribution;
    if (localVideo.license) payload.videoLicense = localVideo.license;
    if (localVideo.licenseUrl) payload.videoLicenseUrl = localVideo.licenseUrl;
    if (localVideo.author) payload.videoAuthor = localVideo.author;
    if (localVideo.sha256) payload.videoSha256 = localVideo.sha256;
    if (typeof localVideo.durationSeconds === 'number') {
      payload.videoDurationSeconds = localVideo.durationSeconds;
    }
  }
  return payload;
}

module.exports = { exerciseLocalVideo, catalogPayload };
