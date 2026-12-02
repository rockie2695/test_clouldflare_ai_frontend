class PromptOption {
  final String id; // 唯一標識
  final String labelZh; // 顯示的中文
  final String promptEn; // 自動加入的英文 Prompt
  final String? imageUrl; // 圖片連結（畫家專用）

  const PromptOption({
    required this.id,
    required this.labelZh,
    required this.promptEn,
    this.imageUrl,
  });
}

// ── 圖片風格 (20個) ──
const List<PromptOption> imageStyles = [
  PromptOption(id: 'oil', labelZh: '油畫風格', promptEn: 'oil painting style'),
  PromptOption(id: 'watercolor', labelZh: '水彩風格', promptEn: 'watercolor style'),
  PromptOption(id: 'cyberpunk', labelZh: '賽博朋克', promptEn: 'cyberpunk style'),
  PromptOption(id: 'anime', labelZh: '動漫風格', promptEn: 'anime style'),
  PromptOption(id: 'sketch', labelZh: '素描風格', promptEn: 'pencil sketch style'),
  PromptOption(id: 'pixel', labelZh: '像素風格', promptEn: 'pixel art style'),
  PromptOption(id: 'ghibli', labelZh: '吉卜力風格', promptEn: 'studio ghibli style'),
  PromptOption(
    id: '3d',
    labelZh: '3D 渲染',
    promptEn: '3d render, octane render',
  ),
  PromptOption(
    id: 'realistic',
    labelZh: '寫實風格',
    promptEn: 'photorealistic, highly detailed',
  ),
  PromptOption(id: 'ukiyo', labelZh: '浮世繪', promptEn: 'ukiyo-e style'),
  PromptOption(id: 'ink', labelZh: '水墨畫', promptEn: 'ink wash painting'),
  PromptOption(id: 'clay', labelZh: '黏土風格', promptEn: 'claymation style'),
  PromptOption(id: 'neon', labelZh: '霓虹燈光', promptEn: 'neon lights, glowing'),
  PromptOption(id: 'vintage', labelZh: '復古風格', promptEn: 'vintage retro style'),
  PromptOption(id: 'scifi', labelZh: '科幻風格', promptEn: 'sci-fi, futuristic'),
  PromptOption(id: 'fantasy', labelZh: '奇幻風格', promptEn: 'fantasy, magical'),
  PromptOption(id: 'pop_art', labelZh: '普普藝術', promptEn: 'pop art style'),
  PromptOption(id: 'steampunk', labelZh: '蒸汽朋克', promptEn: 'steampunk style'),
  PromptOption(id: 'low_poly', labelZh: '低多邊形', promptEn: 'low poly style'),
  PromptOption(id: 'vector', labelZh: '矢量插畫', promptEn: 'vector illustration'),
];

// ── 畫家 (20個，附帶 Wikipedia 圖片) ──
const List<PromptOption> artists = [
  PromptOption(
    id: 'qibaishi',
    labelZh: '齊白石',
    promptEn: 'by Qi Baishi',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/f/f2/Ci-Byshi_cikada.jpg',
  ),
  PromptOption(
    id: 'vangogh',
    labelZh: '梵高',
    promptEn: 'by Vincent van Gogh',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/6/66/VanGogh-starry_night_ballance1.jpg',
  ),
  PromptOption(
    id: 'monet',
    labelZh: '莫內',
    promptEn: 'by Claude Monet',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/5/54/Claude_Monet%2C_Impression%2C_soleil_levant.jpg',
  ),
  PromptOption(
    id: 'picasso',
    labelZh: '畢卡索',
    promptEn: 'by Pablo Picasso',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/en/1/1c/Pablo_Picasso%2C_1910%2C_Girl_with_a_Mandolin_%28Fanny_Tellier%29%2C_oil_on_canvas%2C_100.3_x_73.6_cm%2C_Museum_of_Modern_Art_New_York..jpg',
  ),
  PromptOption(
    id: 'davinci',
    labelZh: '達文西',
    promptEn: 'by Leonardo da Vinci',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/e/ec/Mona_Lisa%2C_by_Leonardo_da_Vinci%2C_from_C2RMF_retouched.jpg',
  ),
  PromptOption(
    id: 'hokusai',
    labelZh: '葛飾北齋',
    promptEn: 'by Katsushika Hokusai',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/0/0a/The_Great_Wave_off_Kanagawa.jpg',
  ),
  PromptOption(
    id: 'warhol',
    labelZh: '安迪沃荷',
    promptEn: 'by Andy Warhol',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/a/a3/Campbell%27s_Soup_Cans_by_Andy_Warhol.jpg',
  ),
  PromptOption(
    id: 'murakami',
    labelZh: '村上隆',
    promptEn: 'by Takashi Murakami',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/en/0/0b/%27Cosmos_Ball%27_by_Takashi_Murakami%2C_molded_plastic%2C_2000.jpg',
  ),
  PromptOption(
    id: 'kahlo',
    labelZh: '芙烈達卡蘿',
    promptEn: 'by Frida Kahlo',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/en/1/1e/Frida_Kahlo_%28self_portrait%29.jpg',
  ),
  PromptOption(
    id: 'klimt',
    labelZh: '克林姆',
    promptEn: 'by Gustav Klimt',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/1/18/Gustav_Klimt%2C_1907%2C_Adele_Bloch-Bauer_I%2C_Neue_Galerie_New_York.jpg',
  ),
  PromptOption(
    id: 'dali',
    labelZh: '達利',
    promptEn: 'by Salvador Dali',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/en/8/89/SalvadorDali-SoftConstructionWithBeans.jpg',
  ),
  PromptOption(
    id: 'magritte',
    labelZh: '馬格利特',
    promptEn: 'by Rene Magritte',
    imageUrl: 'https://upload.wikimedia.org/wikipedia/en/b/b9/MagrittePipe.jpg',
  ),
  PromptOption(
    id: 'hopper',
    labelZh: '霍普',
    promptEn: 'by Edward Hopper',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/a/a8/Nighthawks_by_Edward_Hopper_1942.jpg',
  ),
  PromptOption(
    id: 'matisse',
    labelZh: '馬諦斯',
    promptEn: 'by Henri Matisse',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/f/fb/Matisse-Woman-with-a-Hat.jpg',
  ),
  PromptOption(
    id: 'turner',
    labelZh: '透納',
    promptEn: 'by J.M.W. Turner',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/e/ed/Joseph_Mallord_William_Turner_%281775-1851%29_-_Dido_and_Aeneas_-_N00494_-_National_Gallery.jpg',
  ),
  PromptOption(
    id: 'rembrandt',
    labelZh: '林布蘭',
    promptEn: 'by Rembrandt',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/f/f3/Rembrandt_Christ_in_the_Storm_on_the_Lake_of_Galilee.jpg',
  ),
  PromptOption(
    id: 'vermeer',
    labelZh: '維梅爾',
    promptEn: 'by Johannes Vermeer',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/0/0f/1665_Girl_with_a_Pearl_Earring.jpg',
  ),
  PromptOption(
    id: 'rodin',
    labelZh: '羅丹',
    promptEn: 'by Auguste Rodin',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/5/56/The_Thinker%2C_Rodin.jpg',
  ),
  PromptOption(
    id: 'munch',
    labelZh: '孟克',
    promptEn: 'by Edvard Munch',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/c/c5/Edvard_Munch%2C_1893%2C_The_Scream%2C_oil%2C_tempera_and_pastel_on_cardboard%2C_91_x_73_cm%2C_National_Gallery_of_Norway.jpg',
  ),
  PromptOption(
    id: 'seurat',
    labelZh: '秀拉',
    promptEn: 'by Georges Seurat',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/6/67/A_Sunday_on_La_Grande_Jatte%2C_Georges_Seurat%2C_1884.png',
  ),
];

// common words
const List<PromptOption> commonWords = [
  PromptOption(id: 'detailed', labelZh: '細緻', promptEn: 'highly detailed'),
  PromptOption(id: 'masterpiece', labelZh: '傑作', promptEn: 'masterpiece'),
];
