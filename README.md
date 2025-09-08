# AVA Rides

A modern ride-hailing application built with Flutter, Firebase, and Riverpod. AVA Rides connects riders with drivers, offering a seamless and secure transportation experience.

## Features

### Core Features
- **User Authentication**: Phone number-based authentication using Firebase Auth
- **Role-based Access**: Separate interfaces for riders and drivers
- **Real-time Location Tracking**: Live tracking of drivers and ride status
- **Ride Booking**: Request, track, and manage rides in real-time
- **Payment Integration**: Secure payment processing with bKash and other payment methods
- **Push Notifications**: Real-time updates for ride requests, status changes, and promotions
- **Ride History**: View past rides and receipts
- **Rating & Reviews**: Rate and review drivers and rides

### Payment Integration
- **bKash Payment Gateway**: Secure mobile wallet payments
- **Multiple Payment Methods**: Support for credit/debit cards and cash on delivery
- **Payment History**: Track all transactions
- **Secure Transactions**: End-to-end encrypted payment processing

## Tech Stack

### Frontend
- **Framework**: Flutter
- **State Management**: Riverpod
- **UI Components**: Material Design 3
- **Navigation**: Go Router

### Backend
- **Authentication**: Firebase Authentication
- **Database**: Cloud Firestore
- **Storage**: Firebase Storage
- **Hosting**: Firebase Hosting
- **Cloud Functions**: Firebase Cloud Functions

### Third-party Services
- **Maps & Location**: Google Maps Platform
- **Payments**: bKash API
- **Analytics**: Firebase Analytics
- **Crash Reporting**: Firebase Crashlytics

## Getting Started

### Prerequisites
- Flutter SDK (latest stable version)
- Dart SDK (version 3.0.0 or later)
- Android Studio / Xcode (for native development)
- Firebase project with necessary configurations

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/ava-rides.git
   cd ava-rides
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Firebase**
   - Add your `google-services.json` (Android) and `GoogleService-Info.plist` (iOS) files
   - Enable Phone Authentication in Firebase Console
   - Set up Firestore database with appropriate security rules

4. **Configure bKash Payment**
   - Obtain API credentials from bKash
   - Update the configuration in `lib/services/bKash_payment_service.dart`
   - Set up deep linking for payment callbacks

5. **Run the app**
   ```bash
   flutter run
   ```

## Project Structure

```
lib/
├── common/               # Common widgets and utilities
├── driver_app/           # Driver-specific screens and components
├── models/               # Data models
├── providers/            # Riverpod providers
├── rider_app/            # Rider-specific screens and components
├── screens/              # Shared screens
│   └── payment/          # Payment-related screens
├── services/             # Business logic and API calls
├── theme/                # App theming and styling
├── utils/                # Helper functions and utilities
├── main.dart             # App entry point
└── README.md             # Project documentation
```

## Configuration

### Environment Variables
Create a `.env` file in the root directory with the following variables:

```
BKASH_API_KEY=your_bkash_api_key
BKASH_API_SECRET=your_bkash_api_secret
BKASH_USERNAME=your_bkash_username
BKASH_PASSWORD=your_bkash_password
```

### Firebase Configuration
1. Enable Phone Authentication in Firebase Console
2. Set up Firestore with the following collections:
   - `users`
   - `drivers`
   - `rides`
   - `payments`
   - `transactions`

## Payment Integration

### bKash Payment Flow
1. User selects bKash as payment method
2. App initiates payment through bKash API
3. User authenticates and confirms payment in bKash app
4. bKash processes the transaction
5. App receives payment confirmation via deep link
6. Transaction details are saved to Firestore

### Supported Payment Methods
- bKash (primary)
- Credit/Debit Cards
- Cash on Delivery

## Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Flutter Team for the amazing framework
- Firebase for backend services
- bKash for payment integration
- All open-source contributors
