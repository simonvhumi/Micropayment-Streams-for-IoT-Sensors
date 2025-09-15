# 🌊 Micropayment Streams for IoT Sensors

A Clarity smart contract enabling continuous tiny BTC-pegged payments to IoT sensor owners for live data feeds. Perfect for funding decentralized sensor networks with time-locked streaming payments.

## 📋 Features

🔧 **Sensor Registration**: Register IoT sensors with custom data types and rates  
💰 **Payment Streams**: Create continuous micropayment streams to sensor owners  
⏰ **Time-based Payments**: Automatic per-block payment calculations  
🎛️ **Stream Management**: Pause, resume, and top-up active streams  
💸 **Earnings Withdrawal**: Sensor owners can withdraw accumulated payments  
🔒 **Secure Transfers**: Built-in safety checks and authorization controls  

## 🚀 Usage

### Register a Sensor

```clarity
(contract-call? .Micropayment-Streams-for-IoT-Sensors register-sensor "Temperature Sensor" "Building A, Floor 2" "temperature" u10)
```

### Create a Stream

```clarity
;; Fixed duration stream (100 blocks)
(contract-call? .Micropayment-Streams-for-IoT-Sensors create-stream u1 u100)

;; Unlimited stream with initial deposit
(contract-call? .Micropayment-Streams-for-IoT-Sensors create-unlimited-stream u1 u1000)
```

### Manage Streams

```clarity
;; Top up a stream
(contract-call? .Micropayment-Streams-for-IoT-Sensors top-up-stream u1 u500)

;; Pause stream
(contract-call? .Micropayment-Streams-for-IoT-Sensors pause-stream u1)

;; Resume stream
(contract-call? .Micropayment-Streams-for-IoT-Sensors resume-stream u1)
```

### Withdraw Earnings

```clarity
(contract-call? .Micropayment-Streams-for-IoT-Sensors withdraw-earnings u1)
```

## 📖 Read-Only Functions

### Get Sensor Information
```clarity
(contract-call? .Micropayment-Streams-for-IoT-Sensors get-sensor-info u1)
```

### Get Stream Information
```clarity
(contract-call? .Micropayment-Streams-for-IoT-Sensors get-stream-info u1)
```

### Check Stream Status
```clarity
(contract-call? .Micropayment-Streams-for-IoT-Sensors get-stream-status u1)
```

### Calculate Available Earnings
```clarity
(contract-call? .Micropayment-Streams-for-IoT-Sensors calculate-available-earnings u1)
```

## 🏗️ Contract Structure

### Data Maps
- **sensors**: Stores sensor registration data and rates
- **streams**: Tracks active payment streams and balances  
- **sensor-balances**: Maintains withdrawable earnings per sensor

### Key Parameters
- **rate-per-block**: STX tokens paid per block for sensor data
- **duration-blocks**: Stream duration in Stacks blocks
- **total-deposited**: Total STX deposited for stream payments
- **start-block**: Block when stream payments begin

## 🛠️ Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm/yarn for testing

### Testing
```bash
clarinet test
```

### Deploy
```bash
clarinet deploy
```

## 💡 Use Cases

🌡️ **Environmental Monitoring**: Weather stations, air quality sensors  
🚗 **Smart Cities**: Traffic sensors, parking availability  
🏭 **Industrial IoT**: Equipment monitoring, predictive maintenance  
🌾 **Agriculture**: Soil moisture, crop health sensors  
⚡ **Energy**: Smart grid monitoring, renewable energy tracking  

## 🔐 Security Features

- Ownership verification for sensor management
- Balance checks before transfers
- Stream state validation
- Time-based payment calculations with overflow protection

## 📄 License

MIT License - See LICENSE file for details

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Submit a pull request

---

Built with ❤️ for the decentralized IoT ecosystem
