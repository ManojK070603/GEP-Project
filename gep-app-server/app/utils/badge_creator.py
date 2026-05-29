import os
import logging
from io import BytesIO
from typing import Tuple
from PIL import Image
from svglib.svglib import svg2rlg
from reportlab.graphics import renderPM

logger = logging.getLogger(__name__)


class BadgeCreator:
    """Create badge images from SVG templates (in-memory, no storage)"""
    
    # YOUR SVG TEMPLATES
    GEP_BADGE_TEMPLATE = os.path.join(os.getcwd(), 'app', 'templates', 'GEP_LOGO.svg')
    GMI_BADGE_TEMPLATE = os.path.join(os.getcwd(), 'app', 'templates', 'GMI_LOGO.svg')
    
    @staticmethod
    def generate_initials(first_name: str, last_name: str) -> str:
        """Generate user initials automatically"""
        first_initial = first_name[0].upper() if first_name else ''
        last_initial = last_name[0].upper() if last_name else ''
        return f"{first_initial}{last_initial}"
    
    @staticmethod
    def create_badge_from_template(
        template_path: str,
        first_name: str, 
        last_name: str, 
        gep_id: str
    ) -> Image.Image:
        """
        Create badge from specific SVG template (in-memory only)
        Uses svglib + reportlab (Windows compatible)
        """
        try:
            # Generate initials
            initials = BadgeCreator.generate_initials(first_name, last_name)
            
            # Read SVG template
            with open(template_path, 'r', encoding='utf-8') as f:
                svg_content = f.read()
            
            # Replace placeholders
            replacements = {
                '{{INITIALS}}': initials,
                '{{GEP_ID}}': gep_id,
                '{{FIRST_NAME}}': first_name.upper(),
                '{{LAST_NAME}}': last_name.upper(),
            }
            
            for placeholder, value in replacements.items():
                svg_content = svg_content.replace(placeholder, value)
            
            # Save modified SVG to temporary BytesIO
            svg_bytes = BytesIO(svg_content.encode('utf-8'))
            
            # Convert SVG to ReportLab Drawing
            drawing = svg2rlg(svg_bytes)
            
            if not drawing:
                raise ValueError("Failed to parse SVG")
            
            # Render to PNG bytes using reportlab
            png_bytes = BytesIO()
            renderPM.drawToFile(drawing, png_bytes, fmt='PNG', dpi=72)
            png_bytes.seek(0)
            
            # Convert to PIL Image (in-memory)
            badge_image = Image.open(png_bytes)
            
            # Resize to 400x400 if needed
            if badge_image.size != (400, 400):
                badge_image = badge_image.resize((400, 400), Image.Resampling.LANCZOS)
            
            logger.info(f"Badge created with initials: {initials}, GEP ID: {gep_id}")
            
            return badge_image
            
        except FileNotFoundError:
            logger.error(f"SVG template not found at {template_path}")
            raise
        except Exception as e:
            logger.error(f"Error creating badge: {str(e)}")
            raise
    
    @staticmethod
    def create_both_badges(
        first_name: str, 
        last_name: str, 
        gep_id: str
    ) -> Tuple[Image.Image, Image.Image]:
        """
        Create BOTH GEP and GMI badges for a user (in-memory only)
        Windows compatible using svglib + reportlab
        """
        # Create GEP Badge (Blue theme)
        gep_badge_image = BadgeCreator.create_badge_from_template(
            template_path=BadgeCreator.GEP_BADGE_TEMPLATE,
            first_name=first_name,
            last_name=last_name,
            gep_id=gep_id
        )
        
        # Create GMI Badge (Green theme)
        gmi_badge_image = BadgeCreator.create_badge_from_template(
            template_path=BadgeCreator.GMI_BADGE_TEMPLATE,
            first_name=first_name,
            last_name=last_name,
            gep_id=gep_id
        )
        
        logger.info(f"Created both badges in-memory for {gep_id}")
        
        return gep_badge_image, gmi_badge_image