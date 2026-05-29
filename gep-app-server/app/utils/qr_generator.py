import segno
import secrets
import logging
import os
from datetime import datetime
from typing import Tuple
from PIL import Image
from io import BytesIO

logger = logging.getLogger(__name__)


class QRCodeGenerator:
    """Generate QR codes with embedded badges and save to disk"""
    
    QR_DIR = os.path.join(os.getcwd(), 'static', 'qr_codes')
    
    @staticmethod
    def initialize_directories():
        """Create QR code directory if it doesn't exist"""
        os.makedirs(QRCodeGenerator.QR_DIR, exist_ok=True)
    
    @staticmethod
    def generate_secure_token(length: int = 32) -> str:
        """Generate cryptographically secure token"""
        return secrets.token_urlsafe(length)
    
    @staticmethod
    def create_qr_with_badge(
        url: str, 
        badge_image: Image.Image, 
        output_filename: str,
        qr_color: str = '#1e3a8a'
    ) -> str:
        """
        Create QR code with embedded badge and save to disk
        
        Args:
            url: URL to encode in QR
            badge_image: PIL Image object of the badge
            output_filename: Filename for QR code
            qr_color: Hex color for QR code modules
            
        Returns:
            Relative path to saved QR image
        """
        try:
            QRCodeGenerator.initialize_directories()
            
            # Create QR code with high error correction
            qr = segno.make(url, error='h', boost_error=True)
            
            # Save QR to bytes
            qr_buffer = BytesIO()
            qr.save(qr_buffer, kind='png', scale=10, border=2, dark=qr_color, light='white')
            qr_buffer.seek(0)
            
            # Open QR as PIL Image
            qr_img = Image.open(qr_buffer)
            
            # Resize badge (25% of QR size)
            qr_width, qr_height = qr_img.size
            badge_size = int(qr_width * 0.25)
            badge_resized = badge_image.resize((badge_size, badge_size), Image.Resampling.LANCZOS)
            
            # Create white border around badge
            border_size = 10
            badge_with_border = Image.new('RGB', 
                                         (badge_size + border_size * 2, badge_size + border_size * 2), 
                                         'white')
            badge_with_border.paste(badge_resized, (border_size, border_size))
            
            # Calculate center position
            badge_pos = ((qr_width - badge_with_border.size[0]) // 2,
                        (qr_height - badge_with_border.size[1]) // 2)
            
            # Paste badge onto QR
            qr_img.paste(badge_with_border, badge_pos)
            
            # Save to disk
            output_path = os.path.join(QRCodeGenerator.QR_DIR, output_filename)
            qr_img.save(output_path, 'PNG')
            
            # Return relative path
            relative_path = f"static/qr_codes/{output_filename}"
            logger.info(f"QR code saved: {relative_path}")
            
            return relative_path
            
        except Exception as e:
            logger.error(f"Error creating QR code: {str(e)}")
            raise
    
    @staticmethod
    def generate_both_qr_codes(
        gep_lead_link: str, 
        student_lead_link: str,
        gep_badge_image: Image.Image,
        gmi_badge_image: Image.Image,
        gep_id: str
    ) -> Tuple[str, str]:
        """
        Generate TWO QR codes with different badges
        
        Args:
            gep_lead_link: GEP lead capture link
            student_lead_link: Student lead capture link
            gep_badge_image: GEP badge (blue) to embed in QR 1
            gmi_badge_image: GMI badge (green) to embed in QR 2
            gep_id: GEP ID for filename
            
        Returns:
            Tuple of (gep_qr_path, student_qr_path)
        """
        timestamp = datetime.utcnow().strftime('%Y%m%d_%H%M%S')
        
        # QR 1: GEP Lead Capture with GEP Badge (Blue)
        gep_qr_filename = f"{gep_id}_gep_qr_{timestamp}.png"
        gep_qr_path = QRCodeGenerator.create_qr_with_badge(
            url=gep_lead_link,
            badge_image=gep_badge_image,
            output_filename=gep_qr_filename,
            qr_color='#1e3a8a'  # Dark blue to match GEP badge
        )
        
        # QR 2: Student Lead Capture with GMI Badge (Green)
        student_qr_filename = f"{gep_id}_student_qr_{timestamp}.png"
        student_qr_path = QRCodeGenerator.create_qr_with_badge(
            url=student_lead_link,
            badge_image=gmi_badge_image,
            output_filename=student_qr_filename,
            qr_color='#16a34a'  # Green to match GMI badge
        )
        
        logger.info(f"Generated both QR codes for {gep_id}")
        
        return gep_qr_path, student_qr_path
    
    @staticmethod
    def get_public_url(relative_path: str) -> str:
        """Convert relative path to public URL"""
        if not relative_path:
            return None
        
        base_url = os.getenv('APP_BASE_URL', 'http://localhost:5000')
        return f"{base_url}/{relative_path}"