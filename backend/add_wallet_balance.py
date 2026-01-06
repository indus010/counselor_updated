"""
Script to add wallet balance to a user for testing calls.

Usage:
    python add_wallet_balance.py <username> <amount>
    
Example:
    python add_wallet_balance.py sairam 500
"""
import os
import sys
import django

# Setup Django
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'core.settings')
django.setup()

from django.contrib.auth import get_user_model
from api.models import UserProfile

User = get_user_model()


def add_wallet_balance(username: str, amount: int):
    """Add wallet balance to a user."""
    try:
        user = User.objects.get(username=username)
        profile, created = UserProfile.objects.get_or_create(user=user)
        
        old_balance = profile.wallet_minutes
        profile.wallet_minutes += amount
        profile.save()
        
        print(f"✅ Successfully added Rs {amount} to {username}'s wallet")
        print(f"   Old balance: Rs {old_balance}")
        print(f"   New balance: Rs {profile.wallet_minutes}")
        
        if profile.wallet_minutes >= 100:
            print(f"   ✓ User can now make calls (minimum Rs 100 required)")
        else:
            print(f"   ⚠ User still needs Rs {100 - profile.wallet_minutes} more to make calls")
            
    except User.DoesNotExist:
        print(f"❌ Error: User '{username}' not found")
        print("\nAvailable users:")
        for u in User.objects.all()[:10]:
            print(f"  - {u.username}")
    except Exception as e:
        print(f"❌ Error: {e}")


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("Usage: python add_wallet_balance.py <username> <amount>")
        print("\nExample: python add_wallet_balance.py sairam 500")
        sys.exit(1)
    
    username = sys.argv[1]
    try:
        amount = int(sys.argv[2])
        if amount <= 0:
            print("❌ Error: Amount must be positive")
            sys.exit(1)
    except ValueError:
        print("❌ Error: Amount must be a number")
        sys.exit(1)
    
    add_wallet_balance(username, amount)
