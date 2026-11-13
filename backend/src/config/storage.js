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
    // File was uploaded via multer into temporary or direct location
    const targetDir = category === 'avatars' ? this.avatarDir : this.mediaDir;
    const extension = path.extname(file.originalname).toLowerCase();
    const uniqueFilename = `${Date.now()}_${Math.random().toString(36).substring(2, 9)}${extension}`;
    const destinationPath = path.join(targetDir, uniqueFilename);

    if (file.path) {
      fs.copyFileSync(file.path, destinationPath);
      // Clean up multer tmp if needed
      if (file.path !== destinationPath && fs.existsSync(file.path)) {
        fs.unlinkSync(file.path);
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
      fs.unlinkSync(fullPath);
    }
  }
}

// Storage abstraction (can switch to SupabaseStorageProvider when SUPABASE_URL configured)
const storage = new LocalStorageProvider();

module.exports = storage;
