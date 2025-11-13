import React, { useState } from 'react';
import bgImage from '../assets/bg.png';
import { supabase } from '../supabaseClient';

const JoinAndPay = () => {
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [contact, setContact] = useState('');

  const handlePayment = () => {
    const options = {
      key: "rzp_test_iSvrQqTNwRSpYm", // your Razorpay test key
      amount: "50000", // Amount in paise (INR 500)
      currency: "INR",
      name: "Club Website",
      description: "Event Participation Payment",
      handler: async function (response) {
        alert("Payment successful! Payment ID: " + response.razorpay_payment_id);

        // Insert payment record into Supabase
        const { error } = await supabase.from('payments').insert([
          {
            payment_id: response.razorpay_payment_id,
            name,
            email,
            contact,
            amount: 500
          }
        ]);

        if (error) {
          console.error('Error inserting data:', error);
          alert('Failed to save payment in database.');
        } else {
          alert('Payment saved in Supabase successfully!');
          setName('');
          setEmail('');
          setContact('');
        }
      },
      prefill: {
        name,
        email,
        contact
      },
      theme: {
        color: "#F37254"
      }
    };

    const rzp = new window.Razorpay(options);
    rzp.open();
  };

  return (
    <div
      className="min-h-screen flex flex-col justify-center items-center bg-cover bg-center"
      style={{ backgroundImage: `url(${bgImage})` }}
    >
      <div className="bg-black bg-opacity-60 p-10 rounded-lg text-center shadow-xl max-w-md w-full">
        <h1 className="text-3xl font-bold text-white mb-6">Join & Pay</h1>

        <input
          className="w-full p-2 rounded mb-3"
          placeholder="Name"
          value={name}
          onChange={(e) => setName(e.target.value)}
        />
        <input
          className="w-full p-2 rounded mb-3"
          placeholder="Email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
        />
        <input
          className="w-full p-2 rounded mb-6"
          placeholder="Contact"
          value={contact}
          onChange={(e) => setContact(e.target.value)}
        />

        <button
          className="px-6 py-3 bg-green-600 text-white rounded-md text-lg font-medium hover:bg-green-700 transition duration-300"
          onClick={handlePayment}
        >
          Proceed to Payment (₹500)
        </button>
      </div>
    </div>
  );
};

export default JoinAndPay;
