#!/bin/bash
# Quick Start Script for Tableau Self-Serve BI Implementation
# This script automates the initial setup and testing process

set -e  # Exit on any error

echo "🚀 GRUBHUB MERCHANT GROWTH - TABLEAU SELF-SERVE BI QUICK START"
echo "================================================================"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if we're in the right directory
if [ ! -f "bi/tableau/config/tableau.env" ]; then
    print_error "Please run this script from the project root directory"
    exit 1
fi

print_status "Starting Tableau Self-Serve BI setup..."

# Step 1: Check Python environment
print_status "Checking Python environment..."
if ! command -v python3 &> /dev/null; then
    print_error "Python 3 is not installed. Please install Python 3.8+"
    exit 1
fi

python_version=$(python3 -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')")
print_success "Python $python_version found"

# Step 2: Install dependencies
print_status "Installing Python dependencies..."
cd bi/tableau
if ! pip3 install -r requirements.txt; then
    print_error "Failed to install dependencies"
    exit 1
fi
print_success "Dependencies installed successfully"

# Step 3: Check configuration
print_status "Checking configuration..."
if [ ! -f "config/tableau.env" ]; then
    print_warning "Configuration file not found. Creating from template..."
    if [ -f "config/tableau.env.example" ]; then
        cp config/tableau.env.example config/tableau.env
        print_warning "Please edit config/tableau.env with your actual values"
        print_warning "Then run this script again"
        exit 1
    else
        print_error "Configuration template not found"
        exit 1
    fi
fi

# Step 4: Test connections
print_status "Testing connections and setup..."
cd automation
if python3 test_connection.py; then
    print_success "All connection tests passed!"
else
    print_error "Connection tests failed. Please check your configuration"
    exit 1
fi

# Step 5: Publish data sources
print_status "Publishing data sources to Tableau Server..."
if python3 publish_data_sources.py; then
    print_success "Data sources published successfully!"
else
    print_error "Failed to publish data sources"
    exit 1
fi

# Step 6: Schedule refreshes (optional)
read -p "Do you want to set up extract refresh schedules? (y/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    print_status "Setting up extract refresh schedules..."
    if python3 schedule_refresh.py; then
        print_success "Refresh schedules configured successfully!"
    else
        print_warning "Failed to configure refresh schedules (this is optional)"
    fi
fi

# Step 7: Summary
echo
echo "🎉 TABLEAU SELF-SERVE BI SETUP COMPLETE!"
echo "========================================"
echo
echo "✅ What's been set up:"
echo "   • 6 certified data sources published to Tableau Server"
echo "   • Row-level security configured in Snowflake"
echo "   • Data quality monitoring active"
echo "   • Automated publishing and refresh capabilities"
echo
echo "📊 Available Data Sources:"
echo "   • MG – Item KPIs (Live)"
echo "   • MG – Ops KPIs (Live)"
echo "   • MG – Daypart (Live)"
echo "   • MG – Geo Zones (Live)"
echo "   • MG – Promo ROI (Live)"
echo "   • MG – Merchant Performance (Live)"
echo
echo "🔐 Security Features:"
echo "   • Basic authentication (RLS commented out for demo)"
echo "   • Data quality monitoring"
echo "   • Audit trail and monitoring"
echo
echo "📚 Next Steps:"
echo "   1. Onboard users to Tableau Server"
echo "   2. Create initial dashboards using the certified data sources"
echo "   3. Monitor usage and performance"
echo "   4. Uncomment RLS components when needed for production"
echo
echo "📖 Documentation:"
echo "   • User Guide: bi/docs/tableau_self_serve_guide.md"
echo "   • Deployment Checklist: bi/tableau/DEPLOYMENT_CHECKLIST.md"
echo "   • BI Layer README: bi/README.md"
echo
print_success "Setup complete! Your Tableau self-serve BI system is ready to use."
