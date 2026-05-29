#!/usr/bin/env python3
"""
Refresh Token Monitoring Utility

This script provides monitoring and management tools for refresh tokens:
1. View active refresh tokens
2. Monitor usage patterns
3. Check blacklisted tokens
4. Clean up expired tokens
"""

import redis
import json
import sys
from datetime import datetime, timedelta
from typing import List, Dict, Optional


class RefreshTokenMonitor:
    """Monitor and manage refresh tokens."""
    
    def __init__(self, redis_url: str = "redis://localhost:6379/0"):
        try:
            self.redis_client = redis.from_url(redis_url, decode_responses=True)
            self.redis_client.ping()
            print(f"✅ Connected to Redis: {redis_url}")
        except Exception as e:
            print(f"❌ Failed to connect to Redis: {e}")
            sys.exit(1)
    
    def get_active_refresh_tokens(self) -> List[Dict]:
        """Get all active refresh tokens with usage counts."""
        try:
            keys = self.redis_client.keys("refresh:*")
            tokens = []
            
            for key in keys:
                jti = key.replace("refresh:", "")
                usage_count = self.redis_client.get(key)
                ttl = self.redis_client.ttl(key)
                
                tokens.append({
                    "jti": jti,
                    "usage_count": int(usage_count) if usage_count else 0,
                    "ttl_seconds": ttl,
                    "expires_at": datetime.now() + timedelta(seconds=ttl) if ttl > 0 else None
                })
            
            return sorted(tokens, key=lambda x: x["usage_count"], reverse=True)
            
        except Exception as e:
            print(f"❌ Error getting active tokens: {e}")
            return []
    
    def get_blacklisted_tokens(self) -> List[Dict]:
        """Get all blacklisted tokens."""
        try:
            keys = self.redis_client.keys("blacklist:*")
            tokens = []
            
            for key in keys:
                jti = key.replace("blacklist:", "")
                ttl = self.redis_client.ttl(key)
                
                tokens.append({
                    "jti": jti,
                    "ttl_seconds": ttl,
                    "expires_at": datetime.now() + timedelta(seconds=ttl) if ttl > 0 else None
                })
            
            return sorted(tokens, key=lambda x: x["ttl_seconds"], reverse=True)
            
        except Exception as e:
            print(f"❌ Error getting blacklisted tokens: {e}")
            return []
    
    def get_token_stats(self) -> Dict:
        """Get overall token statistics."""
        active_tokens = self.get_active_refresh_tokens()
        blacklisted_tokens = self.get_blacklisted_tokens()
        
        if not active_tokens:
            return {
                "total_active": 0,
                "total_blacklisted": len(blacklisted_tokens),
                "high_usage_tokens": 0,
                "average_usage": 0,
                "max_usage": 0
            }
        
        usage_counts = [token["usage_count"] for token in active_tokens]
        high_usage_count = len([count for count in usage_counts if count >= 5])
        
        return {
            "total_active": len(active_tokens),
            "total_blacklisted": len(blacklisted_tokens),
            "high_usage_tokens": high_usage_count,
            "average_usage": sum(usage_counts) / len(usage_counts),
            "max_usage": max(usage_counts),
            "min_usage": min(usage_counts)
        }
    
    def display_active_tokens(self, limit: int = 20):
        """Display active refresh tokens."""
        print("\n🔄 Active Refresh Tokens")
        print("=" * 80)
        
        tokens = self.get_active_refresh_tokens()
        
        if not tokens:
            print("No active refresh tokens found.")
            return
        
        print(f"{'JTI (First 8)':<12} {'Usage':<8} {'TTL':<12} {'Expires At':<20} {'Status'}")
        print("-" * 80)
        
        for token in tokens[:limit]:
            jti_short = token["jti"][:8]
            usage = token["usage_count"]
            ttl = f"{token['ttl_seconds']}s" if token["ttl_seconds"] > 0 else "Expired"
            expires = token["expires_at"].strftime("%Y-%m-%d %H:%M") if token["expires_at"] else "N/A"
            
            # Status indicators
            status = "🟢 Normal"
            if usage >= 8:
                status = "🔴 High Usage"
            elif usage >= 5:
                status = "🟡 Medium Usage"
            
            print(f"{jti_short:<12} {usage:<8} {ttl:<12} {expires:<20} {status}")
    
    def display_blacklisted_tokens(self, limit: int = 20):
        """Display blacklisted tokens."""
        print("\n🚫 Blacklisted Tokens")
        print("=" * 60)
        
        tokens = self.get_blacklisted_tokens()
        
        if not tokens:
            print("No blacklisted tokens found.")
            return
        
        print(f"{'JTI (First 8)':<12} {'TTL':<12} {'Expires At':<20}")
        print("-" * 60)
        
        for token in tokens[:limit]:
            jti_short = token["jti"][:8]
            ttl = f"{token['ttl_seconds']}s" if token["ttl_seconds"] > 0 else "Expired"
            expires = token["expires_at"].strftime("%Y-%m-%d %H:%M") if token["expires_at"] else "N/A"
            
            print(f"{jti_short:<12} {ttl:<12} {expires:<20}")
    
    def display_stats(self):
        """Display token statistics."""
        print("\n📊 Token Statistics")
        print("=" * 40)
        
        stats = self.get_token_stats()
        
        print(f"Active Tokens:      {stats['total_active']}")
        print(f"Blacklisted Tokens: {stats['total_blacklisted']}")
        print(f"High Usage Tokens:  {stats['high_usage_tokens']}")
        
        if stats['total_active'] > 0:
            print(f"Average Usage:      {stats['average_usage']:.1f}")
            print(f"Max Usage:          {stats['max_usage']}")
            print(f"Min Usage:          {stats['min_usage']}")
    
    def cleanup_expired_tokens(self) -> int:
        """Clean up expired tokens and return count."""
        print("\n🧹 Cleaning up expired tokens...")
        
        # Get all refresh and blacklist keys
        refresh_keys = self.redis_client.keys("refresh:*")
        blacklist_keys = self.redis_client.keys("blacklist:*")
        
        expired_count = 0
        
        # Check refresh tokens
        for key in refresh_keys:
            ttl = self.redis_client.ttl(key)
            if ttl <= 0:  # Expired or no expiry set
                self.redis_client.delete(key)
                expired_count += 1
        
        # Check blacklisted tokens
        for key in blacklist_keys:
            ttl = self.redis_client.ttl(key)
            if ttl <= 0:  # Expired or no expiry set
                self.redis_client.delete(key)
                expired_count += 1
        
        print(f"✅ Cleaned up {expired_count} expired tokens")
        return expired_count
    
    def blacklist_token_by_jti(self, jti: str, ttl: int = 2592000):
        """Manually blacklist a token by JTI."""
        try:
            # Add to blacklist
            self.redis_client.setex(f"blacklist:{jti}", ttl, "true")
            
            # Remove from active tracking
            self.redis_client.delete(f"refresh:{jti}")
            
            print(f"✅ Token {jti[:8]}... has been blacklisted")
            
        except Exception as e:
            print(f"❌ Error blacklisting token: {e}")
    
    def monitor_live(self, interval: int = 30):
        """Live monitoring of token activity."""
        print(f"\n👁️  Live Token Monitoring (refresh every {interval}s)")
        print("Press Ctrl+C to stop")
        print("=" * 60)
        
        try:
            import time
            while True:
                # Clear screen (works on most terminals)
                print("\033[2J\033[H")
                
                print(f"🕐 Last Updated: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
                self.display_stats()
                self.display_active_tokens(10)
                
                print(f"\n⏳ Next update in {interval} seconds...")
                time.sleep(interval)
                
        except KeyboardInterrupt:
            print("\n👋 Monitoring stopped")


def main():
    """Main function with command-line interface."""
    import argparse
    
    parser = argparse.ArgumentParser(description="Refresh Token Monitor")
    parser.add_argument("--redis-url", default="redis://localhost:6379/0", 
                       help="Redis connection URL")
    parser.add_argument("--command", choices=["stats", "active", "blacklisted", "cleanup", "monitor", "blacklist"],
                       default="stats", help="Command to execute")
    parser.add_argument("--limit", type=int, default=20, 
                       help="Limit number of tokens to display")
    parser.add_argument("--jti", help="JTI for blacklist command")
    parser.add_argument("--interval", type=int, default=30, 
                       help="Monitoring interval in seconds")
    
    args = parser.parse_args()
    
    # Initialize monitor
    monitor = RefreshTokenMonitor(args.redis_url)
    
    # Execute command
    if args.command == "stats":
        monitor.display_stats()
    elif args.command == "active":
        monitor.display_active_tokens(args.limit)
    elif args.command == "blacklisted":
        monitor.display_blacklisted_tokens(args.limit)
    elif args.command == "cleanup":
        monitor.cleanup_expired_tokens()
    elif args.command == "monitor":
        monitor.monitor_live(args.interval)
    elif args.command == "blacklist":
        if not args.jti:
            print("❌ --jti is required for blacklist command")
            sys.exit(1)
        monitor.blacklist_token_by_jti(args.jti)


if __name__ == "__main__":
    main()