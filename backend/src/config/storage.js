const fs = require('fs');
const path = require('path');
const env = require('./env');

class LocalStorageProvider {
  constructor() {
    this.uploadDir = env.UPLOAD_DIR;
    this.mediaDir = path.join(this.uploadDir, 'media');
    this.avatarDir = path.join(this.uploadDir, 'avatars');

    if (!fs.existsSync(this.mediaDir)) {
      fs.mkdirSync(this.mediaDir, { recursive: true });
    }
    if (!fs.existsSync(this.avatarDir)) {
      fs.mkdirSync(this.avatarDir, { recursive: true });
    }
  }

  async saveFile(file, category = 'media') {
    const targetDir = category === 'avatars' ? this.avatarDir : this.mediaDir;
    const extension = file.originalname ? path.extname(file.originalname).toLowerCase() : (file.mimetype === 'video/mp4' ? '.mp4' : '.jpg');
    const uniqueFilename = `${Date.now()}_${Math.random().toString(36).substring(2, 9)}${extension}`;
    const destinationPath = path.join(targetDir, uniqueFilename);

    if (file.path) {
      fs.copyFileSync(file.path, destinationPath);
      if (file.path !== destinationPath && fs.existsSync(file.path)) {
        try { fs.unlinkSync(file.path); } catch (_) {}
      }
    } else if (file.buffer) {
      fs.writeFileSync(destinationPath, file.buffer);
    }

    const relativeUrl = `/uploads/${category}/${uniqueFilename}`;
    return {
      filename: uniqueFilename,
      url: relativeUrl,
      mediaType: extension === '.mp4' || extension === '.mov' ? 'video' : 'image',
    };
  }

  async deleteFile(relativeUrl) {
    if (!relativeUrl) return;
    const cleanPath = relativeUrl.replace('/uploads/', '');
    const fullPath = path.join(this.uploadDir, cleanPath);
    if (fs.existsSync(fullPath)) {
      try { fs.unlinkSync(fullPath); } catch (_) {}
    }
  }

  async resolveUrl(url) {
    return url || null;
  }
}

class SupabaseStorageProvider {
  constructor(url, serviceKey) {
    this.url = url.replace(/\/$/, '');
    this.key = serviceKey;
    this._signedUrlCache = new Map();
  }

  _extractBucketAndPath(url) {
    if (!url || typeof url !== 'string') return null;
    if (!url.startsWith(this.url)) return null;
    const match = url.match(/\/storage\/v1\/object\/(?:public\/|sign\/)?([^/?#]+)\/([^?#]+)/);
    if (!match) return null;
    return { bucket: match[1], objectPath: decodeURIComponent(match[2]) };
  }

  async _createSignedUrl(bucket, objectPath, expiresIn = 3600) {
    const cacheKey = `${bucket}/${objectPath}`;
    const cached = this._signedUrlCache.get(cacheKey);
    if (cached && cached.expiresAt > Date.now()) {
      return cached.signedUrl;
    }

    try {
      const signEndpoint = `${this.url}/storage/v1/object/sign/${bucket}/${objectPath}`;
      const res = await fetch(signEndpoint, {
        method: 'POST',
        headers: {
          'Authorization': `Bearer ${this.key}`,
          'apikey': this.key,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({ expiresIn }),
      });

      if (!res.ok) return null;
      const data = await res.json();
      const rawSigned = data.signedURL || data.signedUrl;
      if (!rawSigned) return null;

      const signedUrl = rawSigned.startsWith('http')
        ? rawSigned
        : `${this.url}/storage/v1${rawSigned.startsWith('/') ? '' : '/'}${rawSigned}`;

      // Cache for 50 minutes when expiresIn is 60 minutes
      this._signedUrlCache.set(cacheKey, {
        signedUrl,
        expiresAt: Date.now() + Math.max(expiresIn - 600, 60) * 1000,
      });
      return signedUrl;
    } catch (_) {
      return null;
    }
  }

  async resolveUrl(url) {
    if (!url) return null;
    const parsed = this._extractBucketAndPath(url);
    if (!parsed) return url;
    const signed = await this._createSignedUrl(parsed.bucket, parsed.objectPath);
    return signed || url;
  }

  async saveFile(file, category = 'media') {
    const bucket = category === 'avatars' ? 'avatars' : 'diary_media';
    const extension = file.originalname ? path.extname(file.originalname).toLowerCase() : '.jpg';
    const filename = `${Date.now()}_${Math.random().toString(36).substring(2, 9)}${extension}`;
    const contentType = file.mimetype || 'image/jpeg';

    const fileBuffer = file.path ? fs.readFileSync(file.path) : file.buffer;
    if (file.path && fs.existsSync(file.path)) {
      try { fs.unlinkSync(file.path); } catch (_) {}
    }

    const uploadUrl = `${this.url}/storage/v1/object/${bucket}/${filename}`;
    const res = await fetch(uploadUrl, {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${this.key}`,
        'apikey': this.key,
        'Content-Type': contentType,
      },
      body: fileBuffer,
    });

    if (!res.ok) {
      const errText = await res.text();
      console.warn(`[Supabase Storage] Upload error: ${errText}. Falling back to local storage.`);
      const local = new LocalStorageProvider();
      return local.saveFile({ ...file, buffer: fileBuffer }, category);
    }

    const canonicalUrl = `${this.url}/storage/v1/object/public/${bucket}/${filename}`;
    const resolvedUrl = await this._createSignedUrl(bucket, filename) || canonicalUrl;
    return {
      filename,
      url: canonicalUrl,
      resolvedUrl,
      mediaType: extension === '.mp4' || extension === '.mov' ? 'video' : 'image',
    };
  }

  async deleteFile(url) {
    if (!url) return;
    try {
      const parsed = this._extractBucketAndPath(url);
      if (parsed) {
        this._signedUrlCache.delete(`${parsed.bucket}/${parsed.objectPath}`);
        await fetch(`${this.url}/storage/v1/object/${parsed.bucket}/${parsed.objectPath}`, {
          method: 'DELETE',
          headers: {
            'Authorization': `Bearer ${this.key}`,
            'apikey': this.key,
          },
        });
        return;
      }
      const cleanUrl = url.split('?')[0];
      const parts = cleanUrl.split('/');
      const filename = parts.pop();
      const bucket = parts.pop();
      await fetch(`${this.url}/storage/v1/object/${bucket}/${filename}`, {
        method: 'DELETE',
        headers: {
          'Authorization': `Bearer ${this.key}`,
          'apikey': this.key,
        },
      });
    } catch (_) {}
  }
}

// Storage abstraction: Uses Supabase Cloud Storage if configured, otherwise reliable Local Storage
const storage = (process.env.SUPABASE_URL && process.env.SUPABASE_SERVICE_ROLE_KEY)
  ? new SupabaseStorageProvider(process.env.SUPABASE_URL, process.env.SUPABASE_SERVICE_ROLE_KEY)
  : new LocalStorageProvider();

module.exports = storage;
